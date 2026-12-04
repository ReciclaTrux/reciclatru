/// Módulo de inyección de dependencias para el cliente de red (Dio) e interceptores.
library;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reciclatru/data/remote/api_urls.dart';
import 'package:reciclatru/data/remote/auth_interceptor.dart';

import 'session_module.dart';
import 'database_module.dart';
import '../data/remote/offline_read_cache.dart';

/// Comparte el cliente HTTP, la autenticación y las copias de lectura por cuenta.
final dioProvider = Provider<Dio>((ref) {
  final sessionStore = ref.read(sessionStoreProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 60),
      headers: const {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(AuthInterceptor(sessionStore));
  dio.interceptors.add(OfflineReadCache(ref.watch(reciclaTruDatabaseProvider), sessionStore));
  ref.onDispose(() => dio.close());
  return dio;
});
