/// Módulo de inyección de dependencias para la base de datos y preferencias locales.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database/reciclatru_database.dart';
import '../data/local/preferences/user_preferences_store.dart';
import '../domain/repository/auth/last_email_store.dart';

final reciclaTruDatabaseProvider = Provider<ReciclaTruDatabase>((ref) {
  final database = ReciclaTruDatabase();
  ref.onDispose(() => database.close());
  return database;
});

final userPreferencesStoreProvider = Provider<UserPreferencesStore>((ref) => UserPreferencesStore());

/// Expone el contrato que usa LoginViewModel para recuperar el correo guardado.
final lastEmailStoreProvider = Provider<LastEmailStore>((ref) => ref.watch(userPreferencesStoreProvider));
