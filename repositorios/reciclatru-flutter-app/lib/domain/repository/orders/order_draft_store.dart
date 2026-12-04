import '../../../model/orders/order_draft_item.dart';

/// Contrato para recuperar, guardar y limpiar el borrador de publicación.
abstract interface class OrderDraftStore {
  Future<List<OrderDraftItem>> load();
  Future<void> save(List<OrderDraftItem> items);
  Future<void> clear();
}
