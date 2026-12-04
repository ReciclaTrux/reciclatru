import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:sqflite/sqflite.dart';

import '../local/database/reciclatru_database.dart';
import '../local/session/session_store.dart';

/// Guarda lecturas completadas por cuenta. Las escrituras siempre van al servidor.
class OfflineReadCache extends Interceptor {
  OfflineReadCache(this.database, this.sessions);
  final ReciclaTruDatabase database;
  final SessionStore sessions;

  String? _owner(RequestOptions request) {
    final owner = request.extra['requestUser'];
    if (owner is! String || sessions.currentSession?.userId != owner ||
        request.method != 'GET' || request.extra['liveOnly'] == true) return null;
    return owner;
  }

  String _key(RequestOptions request) {
    final uri = request.uri;
    // Con el GPS apagado se recupera la última zona consultada en esta página.
    final query = Map.of(uri.queryParameters)..remove('lat')..remove('lng');
    return uri.replace(queryParameters: query).toString();
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) async {
    final request = response.requestOptions;
    final owner = _owner(request);
    if (owner != null) {
      try {
        final binary = request.responseType == ResponseType.bytes;
        final db = await database.database;
        await db.insert('snapshots', {
          'owner': owner, 'resource': _key(request),
          'payload': binary ? Uint8List.fromList((response.data as List).cast<int>())
              : jsonEncode(response.data),
          'saved': DateTime.now().millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      } catch (_) {
        // Un fallo al guardar la copia no invalida la respuesta del servidor.
      }
    }
    handler.next(response);
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) async {
    final request = error.requestOptions;
    final owner = _owner(request);
    final offline = {DioExceptionType.connectionError, DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout, DioExceptionType.sendTimeout}.contains(error.type);
    if (owner != null && {403, 404, 410}.contains(error.response?.statusCode)) {
      try {
        await (await database.database).delete('snapshots',
            where: 'owner = ? AND resource = ?', whereArgs: [owner, _key(request)]);
      } catch (_) {
        // Se comunica el rechazo de la API incluso si falla la limpieza local.
      }
    }
    if (offline && owner != null) {
      try {
        final rows = await (await database.database).query('snapshots',
            where: 'owner = ? AND resource = ?', whereArgs: [owner, _key(request)]);
        if (rows.isNotEmpty && sessions.currentSession?.userId == owner) {
          final row = rows.single;
          final raw = row['payload'];
          final data = raw is String ? jsonDecode(raw) : raw;
          handler.resolve(Response(requestOptions: request, statusCode: 200,
              data: data, extra: {'savedAt': row['saved']}));
          return;
        }
      } catch (_) {
        // Si tampoco hay una copia legible se conserva el error de conexión.
      }
    }
    handler.next(error);
  }
}
