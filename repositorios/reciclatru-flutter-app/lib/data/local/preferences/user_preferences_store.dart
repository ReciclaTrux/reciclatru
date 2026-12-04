/// Almacén de preferencias simples del usuario (último correo, fechas de sincronización).
library;

import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/repository/auth/last_email_store.dart';

class UserPreferencesStore implements LastEmailStore {
  static const _prefix = 'user_preferences/';

  /// Recupera el último correo asociado a un inicio de sesión exitoso.
  @override
  Future<String?> getLastEmail() async => (await SharedPreferences.getInstance()).getString('${_prefix}last_email');

  /// Persiste el correo sin guardar la contraseña.
  @override
  Future<void> saveLastEmail(String email) async {
    await (await SharedPreferences.getInstance()).setString('${_prefix}last_email', email);
  }

  /// Devuelve la fecha en que se guardó una página de datos.
  Future<DateTime?> getLastSync(String key) async {
    final millis = (await SharedPreferences.getInstance()).getInt('${_prefix}last_sync_$key');
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  /// Registra la fecha de la última respuesta vigente del servidor.
  Future<void> saveLastSync(String key, DateTime time) async {
    await (await SharedPreferences.getInstance()).setInt('${_prefix}last_sync_$key', time.millisecondsSinceEpoch);
  }
}
