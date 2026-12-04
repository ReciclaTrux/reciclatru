/// Módulo de inyección de dependencias para el estado de salud del servidor.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repository/health/health_repository_impl.dart';
import '../domain/repository/health/health_repository.dart';
import '../domain/usecase/health/check_backend_health_use_case.dart';
import 'network_module.dart';

final healthRepositoryProvider = Provider<HealthRepository>((ref) => HealthRepositoryImpl(ref.watch(dioProvider)));
final checkBackendHealthUseCaseProvider = Provider<CheckBackendHealthUseCase>((ref) => CheckBackendHealthUseCase(ref.watch(healthRepositoryProvider)));
