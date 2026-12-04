/// Interceptor de Dio para adjuntar la cabecera de autorización a las peticiones HTTP.
library;

import 'package:dio/dio.dart';

import 'api_urls.dart';

import '../local/session/session_store.dart';
import '../../model/session/sign_out_reason.dart';

/// Agrega el token y expira solo las solicitudes protegidas con respuesta 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._sessionStore);
  final SessionStore _sessionStore;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final owner = options.extra['expectedUser'];
    if (owner != null && owner != _sessionStore.currentSession?.userId) {
      handler.reject(DioException(requestOptions: options, type: DioExceptionType.cancel));
      return;
    }
    options.extra['requestUser'] = _sessionStore.currentSession?.userId;
    final token = _sessionStore.currentSession?.token;
    final uri = options.uri;
    final sameOrigin = uri.hasAuthority && uri.origin == Uri.parse(apiBaseUrl).origin;
    if (sameOrigin && token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final sentAuthorization = err.requestOptions.headers['Authorization'];
    if (err.response?.statusCode == 401 &&
        _sessionStore.currentSession != null &&
        sentAuthorization == 'Bearer ${_sessionStore.currentSession!.token}') {
      await _sessionStore.clear(SignOutReason.expired);
    }
    handler.next(err);
  }
}
