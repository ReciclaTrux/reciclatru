/// Guarda los materiales y pesos escritos en el formulario de publicación en SQLite.
library;

import 'package:sqflite/sqflite.dart';

import '../../../model/orders/order_draft_item.dart';
import 'reciclatru_database.dart';

/// DAO encargado de guardar y recuperar borradores de publicaciones de reciclaje.
class OrderDraftDao {
  const OrderDraftDao(this._database);

  /// Base de datos SQLite del proyecto.
  final ReciclaTruDatabase _database;

  /// Reemplaza el borrador del usuario en una operación atómica.
  Future<void> replaceAll(String userId, List<OrderDraftItem> items) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete('order_draft_items', where: 'userId = ?', whereArgs: [userId]);
      for (var index = 0; index < items.length; index++) {
        await txn.insert('order_draft_items', {
          'userId': userId,
          'position': index,
          'description': items[index].description,
          'weight': items[index].weight,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  /// Recupera los ítems del borrador del usuario.
  Future<List<OrderDraftItem>> getAll(String userId) async {
    final db = await _database.database;
    final rows = await db.query('order_draft_items', where: 'userId = ?', whereArgs: [userId], orderBy: 'position ASC');
    return rows.map((row) => OrderDraftItem(description: row['description'] as String, weight: row['weight'] as String)).toList();
  }

  /// Elimina los ítems del borrador del usuario.
  Future<void> clear(String userId) async {
    await (await _database.database).delete('order_draft_items', where: 'userId = ?', whereArgs: [userId]);
  }
}
