import 'package:flutter/foundation.dart';

// URL base del servidor de ReciclaTru.
// Permite cambiar la dirección del servidor al compilar la aplicación.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://reciclatru.onrender.com/api/v1',
);

// Convierte las rutas relativas de las imágenes en URL completas
// para que puedan visualizarse correctamente en la aplicación.
String toAbsoluteApiUrl(String value) {
  var url = value.trim();

  if (url.isEmpty) return url;

  // En Android emulador, redirigir localhost o 127.0.0.1 a 10.0.2.2
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    if (url.contains('://localhost')) {
      url = url.replaceFirst('://localhost', '://10.0.2.2');
    } else if (url.contains('://127.0.0.1')) {
      url = url.replaceFirst('://127.0.0.1', '://10.0.2.2');
    }
  }

  if (url.startsWith('http://') || url.startsWith('https://') || url.startsWith('blob:') || url.startsWith('data:')) {
    return url;
  }

  final origin = Uri.parse(apiBaseUrl).origin;

  return '$origin${url.startsWith('/') ? url : '/$url'}';
}

// Procesa las direcciones de las imágenes de una publicación,
// incluyendo miniaturas, imágenes individuales y listas de fotografías,
// conservando los demás datos del JSON recibido del servidor.
Map<String, dynamic> withAbsoluteApiImageUrls(Map<String, dynamic> json) {
  final photos = json['photos'];

  return {
    ...json,
    if (json['thumbnailUrl'] != null)
      'thumbnailUrl': toAbsoluteApiUrl(json['thumbnailUrl'].toString()),
    if (json['url'] != null) 'url': toAbsoluteApiUrl(json['url'].toString()),
    if (photos is List)
      'photos': photos.whereType<Map>().map((photo) {
        final item = Map<String, dynamic>.from(photo);
        final url = item['url'];

        if (url != null) {
          item['url'] = toAbsoluteApiUrl(url.toString());
        }

        return item;
      }).toList(),
  };
}
