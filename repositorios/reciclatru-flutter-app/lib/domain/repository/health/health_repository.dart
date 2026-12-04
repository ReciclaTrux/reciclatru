/// Contrato para verificar si el backend acepta solicitudes.
abstract interface class HealthRepository {
  Future<bool> isBackendUp();
}
