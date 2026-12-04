/// Modela el resultado de una aceptación hecha por el reciclador.
enum AcceptanceLabel { awaitingConfirmation, chosen, notChosen, cancelledByNeighbor, collected }

enum AcceptancesTab { active, history }

class MyAcceptance {
  const MyAcceptance({required this.orderId, required this.label, required this.zone, required this.totalWeightKg, this.acceptedAt});
  final String orderId;
  final AcceptanceLabel label;
  final String zone;
  final double totalWeightKg;
  final DateTime? acceptedAt;
}

/// Una página de resultados conserva el cursor para continuar la paginación.
class MyAcceptancesPage {
  const MyAcceptancesPage({required this.items, this.nextCursor, this.savedAt});
  final List<MyAcceptance> items;
  final String? nextCursor;
  final DateTime? savedAt;
}
