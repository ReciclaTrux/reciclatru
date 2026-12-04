/// Lee y reemplaza los resúmenes de pedidos guardados para el vecino en SQLite.
library;

import 'package:sqflite/sqflite.dart';

import '../../../model/orders/order.dart';
import 'reciclatru_database.dart';

/// DAO encargado de administrar la persistencia de resúmenes de pedidos en SQLite.
class OrderSummaryDao {
  const OrderSummaryDao(this._database);

  /// Base de datos SQLite local.
  final ReciclaTruDatabase _database;

  /// Sustituye una pestaña completa dentro de una transacción y conserva el orden.
  Future<void> replaceAll(String userId, OrdersTab tab, List<OrderSummary> items) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete('order_summaries', where: 'userId = ? AND tab = ?', whereArgs: [userId, tab.name]);
      for (var index = 0; index < items.length; index++) {
        final item = items[index];
        await txn.insert('order_summaries', {
          'userId': userId,
          'tab': tab.name,
          'id': item.id,
          'position': index,
          'status': item.status.name,
          'itemCount': item.itemCount,
          'totalWeightKg': item.totalWeightKg,
          'acceptanceCount': item.acceptanceCount,
          'chosenRecyclerName': item.chosenRecyclerName,
          'createdAtMillis': item.createdAt?.millisecondsSinceEpoch,
          'thumbnailUrl': item.thumbnailUrl,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  /// Devuelve solo filas del usuario y pestaña solicitados.
  Future<List<OrderSummary>> getAll(String userId, OrdersTab tab) async {
    final db = await _database.database;
    final rows = await db.query('order_summaries', where: 'userId = ? AND tab = ?', whereArgs: [userId, tab.name], orderBy: 'position ASC');
    return rows.map(_fromRow).whereType<OrderSummary>().toList();
  }

  /// Convierte una fila de la base de datos a un objeto [OrderSummary].
  OrderSummary? _fromRow(Map<String, Object?> row) {
    final matchingStatuses = OrderStatus.values.where((item) => item.name == row['status']);
    if (matchingStatuses.isEmpty) return null;
    final status = matchingStatuses.first;
    final millis = row['createdAtMillis'] as int?;
    return OrderSummary(
      id: row['id'] as String,
      status: status,
      itemCount: row['itemCount'] as int,
      totalWeightKg: (row['totalWeightKg'] as num).toDouble(),
      acceptanceCount: row['acceptanceCount'] as int?,
      chosenRecyclerName: row['chosenRecyclerName'] as String?,
      createdAt: millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis),
      thumbnailUrl: row['thumbnailUrl'] as String?,
    );
  }
}
