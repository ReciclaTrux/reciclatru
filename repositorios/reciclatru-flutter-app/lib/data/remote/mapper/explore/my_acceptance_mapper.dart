/// Convierte filas de la API de aceptaciones a los modelos utilizados en la app y en el caché local.
library;

import '../../../../model/explore/my_acceptance.dart';
import '../../dto/explore/my_acceptance_dtos.dart';

String acceptancesTabQuery(AcceptancesTab tab) => tab == AcceptancesTab.active ? 'ACTIVE' : 'HISTORY';

MyAcceptancesPage mapMyAcceptances(MyAcceptanceListOutputDto dto) => MyAcceptancesPage(
  items: dto.items.map(_mapOne).whereType<MyAcceptance>().toList(),
  nextCursor: dto.nextCursor,
  savedAt: dto.savedAt,
);

MyAcceptance? _mapOne(Map<String, dynamic> row) {
  final orderId = row['orderId']?.toString();
  final label = switch (row['acceptanceLabel']?.toString()) {
    'AWAITING_CONFIRMATION' => AcceptanceLabel.awaitingConfirmation,
    'CHOSEN' => AcceptanceLabel.chosen,
    'NOT_CHOSEN' => AcceptanceLabel.notChosen,
    'CANCELLED_BY_NEIGHBOR' => AcceptanceLabel.cancelledByNeighbor,
    'COLLECTED' => AcceptanceLabel.collected,
    _ => null,
  };
  if (orderId == null || orderId.trim().isEmpty || label == null) return null;
  return MyAcceptance(
    orderId: orderId,
    label: label,
    zone: row['zone']?.toString() ?? '',
    totalWeightKg: (row['totalWeightKg'] as num?)?.toDouble() ?? 0,
    acceptedAt: DateTime.tryParse(row['acceptedAt']?.toString() ?? ''),
  );
}
