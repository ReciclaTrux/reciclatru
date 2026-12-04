import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http_parser/http_parser.dart';

import '../../../model/orders/order_item.dart';
import '../../../model/session/session.dart';
import '../../remote/dto/orders/order_dtos.dart';
import '../database/reciclatru_database.dart';
import '../session/session_store.dart';
import 'photo_compressor.dart';

/// La cola guarda materiales y fotos juntos antes de cerrar el formulario.
class PublicationQueue {
  PublicationQueue(this.storage, this.sessions, this.dio) {
    sessions.addListener(_sessionChanged);
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => sync());
    unawaited(sync());
  }

  final ReciclaTruDatabase storage;
  final SessionStore sessions;
  final Dio dio;
  final notice = ValueNotifier<String?>(null);
  int? _reviewId;
  bool get needsReview => _reviewId != null;
  final completed = StreamController<void>.broadcast();
  late final Timer _timer;
  bool _busy = false;
  bool _disposed = false;

  Future<void> enqueue(List<OrderItem> items, List<String> paths) async {
    final session = sessions.currentSession;
    if (session == null || session.role != UserRole.neighbor) {
      throw StateError('Se necesita una sesión de vecino.');
    }
    final images = <Uint8List>[];
    final compressor = PhotoCompressor();
    for (final path in paths) {
      images.add(await compressor.compress(path));
    }
    final db = await storage.database;
    await db.transaction((txn) async {
      if (sessions.currentSession?.userId != session.userId) {
        throw StateError('La cuenta cambió antes de guardar.');
      }
      final job = await txn.insert('outbox', {
        'owner': session.userId,
        'items': jsonEncode(items.map((item) => item.toJson()).toList()),
      });
      for (var index = 0; index < images.length; index++) {
        await txn.insert('outbox_photos',
            {'job': job, 'position': index, 'bytes': images[index]});
      }
    });
    _show(session.userId, 'Publicación guardada en el teléfono. Envío pendiente.');
    unawaited(sync());
  }

  void _sessionChanged() {
    _reviewId = null;
    notice.value = null;
    unawaited(sync());
  }

  void _show(String owner, String? message) {
    if (!_disposed && sessions.currentSession?.userId == owner && _reviewId == null) {
      notice.value = message;
    }
  }

  /// El usuario comprueba primero el pedido en el servidor. Si ya se recibió,
  /// se descarta la copia local; si falta, se reanuda desde el último paso confirmado.
  Future<void> resolveReview({required bool retry}) async {
    final owner = sessions.currentSession?.userId;
    final job = _reviewId;
    if (job == null || owner == null) return;
    final db = await storage.database;
    await db.transaction((txn) async {
      final rows = await txn.query('outbox', where: 'id = ? AND owner = ?',
          whereArgs: [job, owner]);
      if (rows.isEmpty || rows.single['phase'] == 'ready') return;
      if (retry) {
        await txn.update('outbox', {'phase': 'ready', 'notice': null},
            where: 'id = ?', whereArgs: [job]);
      } else {
        await txn.delete('outbox_photos', where: 'job = ?', whereArgs: [job]);
        await txn.delete('outbox', where: 'id = ?', whereArgs: [job]);
      }
    });
    if (_disposed || sessions.currentSession?.userId != owner) return;
    _reviewId = null;
    notice.value = retry ? 'Envío pendiente.' : null;
    unawaited(sync());
  }

  void _review(String owner, int id, String message) {
    if (_disposed || sessions.currentSession?.userId != owner || _reviewId != null) return;
    _reviewId = id;
    notice.value = message;
  }

  /// Verifica la conexión con una lectura real antes de enviar una publicación.
  Future<void> sync() async {
    final session = sessions.currentSession;
    if (_disposed || _busy || session == null || session.role != UserRole.neighbor) return;
    _busy = true;
    final owner = session.userId;
    try {
      final db = await storage.database;
      final jobs = await db.query('outbox', where: 'owner = ?', whereArgs: [owner], orderBy: 'id');
      if (jobs.isEmpty) return;
      final options = Options(extra: {'expectedUser': owner, 'liveOnly': true});
      for (final job in jobs) {
        if (_disposed || sessions.currentSession?.userId != owner) return;
        final materials = (jsonDecode(job['items'] as String) as List)
            .map((item) => item['description']).join(', ');
        if (job['phase'] != 'ready') {
          final reason = job['notice'] as String? ?? 'Envío sin confirmar.';
          _review(owner, job['id'] as int, '$materials. $reason');
          continue;
        }
        _show(owner, 'Pendiente de enviar: $materials.');
        await dio.get('/servicing-order/retrieval', options: options,
            queryParameters: {'tab': 'ACTIVE', 'limit': 1});
        final id = job['id'] as int;
        String? remote = job['remote'] as String?;
        // Ante un cierre durante un POST, se conserva el registro para revisión.
        // Sin idempotencia del servidor, repetir ese POST podría duplicar datos.
        Future<void> phase(String value, {String? message}) => db.update(
            'outbox', {'phase': value, 'notice': message},
            where: 'id = ?', whereArgs: [id]).then((_) {});
        try {
          if (remote == null) {
            await phase('sending');
            final response = await dio.post('/servicing-order/initiation', options: options,
                data: {'items': jsonDecode(job['items'] as String)});
            remote = ServicingOrderOutputDto.fromJson(
                Map<String, dynamic>.from(response.data as Map)).record['id'].toString();
            await db.update('outbox', {'remote': remote, 'phase': 'ready'},
                where: 'id = ?', whereArgs: [id]);
          }
          final photos = await db.query('outbox_photos', where: 'job = ?',
              whereArgs: [id], orderBy: 'position');
          for (final photo in photos) {
            await phase('sending');
            await dio.post('/servicing-order/$remote/photo/initiation', options: options,
                data: FormData.fromMap({'file': MultipartFile.fromBytes(
                    photo['bytes'] as Uint8List, filename: 'foto.jpg',
                    contentType: MediaType('image', 'jpeg'))}));
            await db.transaction((txn) async {
              await txn.delete('outbox_photos', where: 'job = ? AND position = ?',
                  whereArgs: [id, photo['position']]);
              await txn.update('outbox', {'phase': 'ready'}, where: 'id = ?', whereArgs: [id]);
            });
          }
          await db.delete('outbox', where: 'id = ?', whereArgs: [id]);
          _show(owner, 'Publicación enviada.');
          if (!_disposed && sessions.currentSession?.userId == owner) completed.add(null);
        } on DioException catch (error) {
          final status = error.response?.statusCode;
          if (error.type == DioExceptionType.connectionTimeout || status == 401 ||
              status == 429 || error.type == DioExceptionType.cancel) {
            await phase('ready');
            return;
          }
          final code = error.response?.data;
          final profileIncomplete = code is Map && code['code'] == 'PROFILE_INCOMPLETE';
          final message = profileIncomplete
              ? 'Completa tu perfil y reintenta el envío.'
              : status != null && status >= 400 && status < 500
              ? 'El servidor rechazó el envío ($status). Revisa tu perfil y el pedido.'
              : 'Envío sin confirmar. Revisa Mis pedidos antes de volver a publicar.';
          await phase('review', message: message);
          _review(owner, id, '$materials. $message');
        }
      }
    } catch (_) {
      // Sin conexión, se conservan los trabajos y se vuelve a comprobar más tarde.
    } finally {
      _busy = false;
    }
  }

  void dispose() {
    _disposed = true;
    _timer.cancel();
    sessions.removeListener(_sessionChanged);
    completed.close();
    notice.dispose();
  }
}
