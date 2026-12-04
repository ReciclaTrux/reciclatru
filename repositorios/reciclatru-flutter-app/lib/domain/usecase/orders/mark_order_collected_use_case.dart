/// Solicita al repositorio que confirme la recolección del pedido.
import '../../../domain/repository/orders/orders_repository.dart';
import '../../../model/orders/order.dart';

class MarkOrderCollectedUseCase {
  const MarkOrderCollectedUseCase(this._repository);
  final OrdersRepository _repository;
  Future<Order> call(String id) => _repository.markCollected(id);
}
