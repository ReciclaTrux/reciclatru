/// Módulo de inyección de dependencias para el módulo de autenticación.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repository/auth/auth_repository_impl.dart' as implementation;
import '../di/network_module.dart';
import '../domain/repository/auth/auth_repository.dart';
import '../domain/usecase/auth/login_use_case.dart';
import '../domain/usecase/auth/logout_use_case.dart';
import '../domain/usecase/auth/register_use_case.dart';
import 'session_module.dart';
import 'database_module.dart';

/// Provee la implementación de autenticación para las pantallas y casos de uso.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => implementation.AuthRepositoryImpl(
    ref.watch(dioProvider),
    ref.watch(sessionStoreProvider),
    ref.watch(reciclaTruDatabaseProvider),
    ref.watch(lastEmailStoreProvider),
  ),
);

/// Casos de uso que consume la capa de presentación.
final loginUseCaseProvider = Provider<LoginUseCase>(
  (ref) => LoginUseCase(ref.watch(authRepositoryProvider)),
);
final registerUseCaseProvider = Provider<RegisterUseCase>(
  (ref) => RegisterUseCase(ref.watch(authRepositoryProvider)),
);
final logoutUseCaseProvider = Provider<LogoutUseCase>(
  (ref) => LogoutUseCase(ref.watch(authRepositoryProvider)),
);
