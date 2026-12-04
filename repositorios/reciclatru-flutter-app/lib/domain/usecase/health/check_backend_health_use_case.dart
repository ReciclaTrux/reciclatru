/// Caso de uso para verificar si el backend está en línea.
library;

import '../../repository/health/health_repository.dart';

class CheckBackendHealthUseCase {
  const CheckBackendHealthUseCase(this._repository);
  final HealthRepository _repository;
  Future<bool> call() => _repository.isBackendUp();
}
