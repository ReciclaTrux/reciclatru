/// Contrato para recordar solo el último correo que inició sesión correctamente.
abstract interface class LastEmailStore {
  Future<String?> getLastEmail();
  Future<void> saveLastEmail(String email);
}
