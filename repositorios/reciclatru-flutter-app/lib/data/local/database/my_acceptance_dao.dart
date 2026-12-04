/// Objeto de acceso a datos (DAO) para las aceptaciones del reciclador en SQLite.
library;

import 'package:sqflite/sqflite.dart';

import '../../../model/explore/my_acceptance.dart';
import 'reciclatru_database.dart';

/// Clase encargada del almacenamiento y consulta local de pedidos aceptados.
class MyAcceptanceDao {
  const MyAcceptanceDao(this._database);

  /// Instancia de la base de datos SQLite.
  final ReciclaTruDatabase _database;

  /// Reemplaza todas las filas de una pestaña para el usuario activo en una transacción atómica.
  Future<void> replaceAll(String userId, AcceptancesTab tab, List<MyAcceptance> items) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete('my_acceptances', where: 'userId = ? AND tab = ?', whereArgs: [userId, tab.name]);
      for (var index = 0; index < items.length; index++) {
        final item = items[index];
        await txn.insert('my_acceptances', {
          'userId': userId,
          'tab': tab.name,
          'orderId': item.orderId,
          'position': index,
          'label': item.label.name,
          'zone': item.zone,
          'totalWeightKg': item.totalWeightKg,
          'acceptedAtMillis': item.acceptedAt?.millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  /// Recupera las aceptaciones locales en el orden de posición guardado.
  Future<List<MyAcceptance>> getAll(String userId, AcceptancesTab tab) async {
    final db = await _database.database;
    final rows = await db.query('my_acceptances', where: 'userId = ? AND tab = ?', whereArgs: [userId, tab.name], orderBy: 'position ASC');
    return rows.map(_fromRow).whereType<MyAcceptance>().toList();
  }

  /// Mapea una fila de la base de datos a un objeto [MyAcceptance].
  MyAcceptance? _fromRow(Map<String, Object?> row) {
    final matchingLabels = AcceptanceLabel.values.where((item) => item.name == row['label']);
    if (matchingLabels.isEmpty) return null;
    final label = matchingLabels.first;
    final millis = row['acceptedAtMillis'] as int?;
    return MyAcceptance(
      orderId: row['orderId'] as String,
      label: label,
      zone: row['zone'] as String,
      totalWeightKg: (row['totalWeightKg'] as num).toDouble(),
      acceptedAt: millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis),
    );
  }
}
