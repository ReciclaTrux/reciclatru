/// Abre la base local SQLite y crea las tablas usadas para el modo sin conexión.
library;

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Configura y gestiona la conexión a la base de datos SQLite local de ReciclaTru.
class ReciclaTruDatabase {
  Database? _database;

  /// Reutiliza la misma conexión para evitar abrir la base en cada operación.
  Future<Database> get database async {
    if (_database != null) return _database!;
    final base = await getDatabasesPath();
    _database = await openDatabase(
      path.join(base, 'reciclatru.db'),
      version: 2,
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) await _offlineTables(db);
      },
      onCreate: (db, version) async {
        await _offlineTables(db);
        await db.execute('''
          CREATE TABLE order_summaries (
            userId TEXT NOT NULL,
            tab TEXT NOT NULL,
            id TEXT NOT NULL,
            position INTEGER NOT NULL,
            status TEXT NOT NULL,
            itemCount INTEGER NOT NULL,
            totalWeightKg REAL NOT NULL,
            acceptanceCount INTEGER,
            chosenRecyclerName TEXT,
            createdAtMillis INTEGER,
            thumbnailUrl TEXT,
            PRIMARY KEY (userId, tab, id)
          )
        ''');
        await db.execute('''
          CREATE TABLE my_acceptances (
            userId TEXT NOT NULL,
            tab TEXT NOT NULL,
            orderId TEXT NOT NULL,
            position INTEGER NOT NULL,
            label TEXT NOT NULL,
            zone TEXT NOT NULL,
            totalWeightKg REAL NOT NULL,
            acceptedAtMillis INTEGER,
            PRIMARY KEY (userId, tab, orderId)
          )
        ''');
        await db.execute('''
          CREATE TABLE order_draft_items (
            userId TEXT NOT NULL,
            position INTEGER NOT NULL,
            description TEXT NOT NULL,
            weight TEXT NOT NULL,
            PRIMARY KEY (userId, position)
          )
        ''');
      },
    );
    return _database!;
  }

  /// Crea las tablas empleadas para la cola de peticiones fuera de línea.
  Future<void> _offlineTables(Database db) async {
    await db.execute('CREATE TABLE snapshots (owner TEXT, resource TEXT, payload BLOB NOT NULL, saved INTEGER NOT NULL, PRIMARY KEY(owner,resource))');
    await db.execute("CREATE TABLE outbox (id INTEGER PRIMARY KEY, owner TEXT NOT NULL, items TEXT NOT NULL, remote TEXT, phase TEXT NOT NULL DEFAULT 'ready', notice TEXT)");
    await db.execute('CREATE TABLE outbox_photos (job INTEGER NOT NULL, position INTEGER NOT NULL, bytes BLOB NOT NULL, PRIMARY KEY(job,position))');
  }

  /// Borra las cachés con identidad de usuario al cerrar sesión voluntariamente.
  Future<void> clearAll() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('snapshots');
      await txn.delete('order_summaries');
      await txn.delete('my_acceptances');
      await txn.delete('order_draft_items');
    });
  }

  /// Cierra la conexión cuando el contenedor de dependencias termina.
  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) await db.close();
  }
}
