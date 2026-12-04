/// Persistencia local en SQLite para los borradores de pedidos de reciclaje.
library;

import '../../../domain/repository/orders/order_draft_store.dart';
import '../../../model/orders/order_draft_item.dart';
import '../../../data/local/session/session_store.dart';
import '../database/order_draft_dao.dart';

class SqfliteOrderDraftStore implements OrderDraftStore {
  const SqfliteOrderDraftStore(this._dao, this._sessionStore);
  final OrderDraftDao _dao;
  final SessionStore _sessionStore;

  @override
  Future<List<OrderDraftItem>> load() async {
    final userId = _sessionStore.currentSession?.userId;
    if (userId == null) return const [];
    return _dao.getAll(userId);
  }

  @override
  Future<void> save(List<OrderDraftItem> items) async {
    final userId = _sessionStore.currentSession?.userId;
    if (userId != null) await _dao.replaceAll(userId, items);
  }

  @override
  Future<void> clear() async {
    final userId = _sessionStore.currentSession?.userId;
    if (userId != null) await _dao.clear(userId);
  }
}
