import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reciclatru/data/remote/api_urls.dart';
import 'package:reciclatru/di/network_module.dart';
import 'package:reciclatru/viewmodel/session/app_session_view_model.dart';

/// Comparte la descarga mientras la miniatura o el visor estén abiertos.
final _photoBytes = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, url) async {
    final session = ref.watch(appSessionViewModelProvider.select((s) => s.session));
    if (session == null) throw StateError('La sesión ha finalizado.');

    final cancel = CancelToken();
    ref.onDispose(cancel.cancel);
    final response = await ref.watch(dioProvider).get<List<int>>(
      url,
      cancelToken: cancel,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': 'image/*'},
      ),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) throw const FormatException('Foto vacía');
    return bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
  },
);

/// Las fotos privadas usan el cliente de la API. Las externas se abren sin credenciales.
class RtOrderPhoto extends ConsumerWidget {
  const RtOrderPhoto({
    super.key,
    required this.source,
    required this.fit,
    this.local = false,
    this.label,
  });

  final String source;
  final BoxFit fit;
  final bool local;
  final String? label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const broken = Center(child: Icon(Icons.broken_image_outlined,
        semanticLabel: 'No se pudo cargar la foto'));
    Widget onError(BuildContext context, Object error, StackTrace? stack) => broken;

    if (local && !kIsWeb) {
      final file = source.startsWith('file:')
          ? File.fromUri(Uri.parse(source))
          : File(source);
      return Image.file(file, fit: fit, semanticLabel: label, errorBuilder: onError);
    }

    final url = local ? source : toAbsoluteApiUrl(source);
    final uri = Uri.tryParse(url);
    if (uri == null) return broken;
    if ((uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty) {
      return ref.watch(_photoBytes(url)).when(
        data: (bytes) => Image.memory(bytes, fit: fit, semanticLabel: label, errorBuilder: onError),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => broken,
      );
    }
    return Image.network(url, fit: fit, semanticLabel: label, errorBuilder: onError);
  }
}
