package pe.edu.upn.reciclatru.viewmodel.orders

import pe.edu.upn.reciclatru.domain.repository.orders.OrderDraftStore
import pe.edu.upn.reciclatru.model.orders.OrderDraftItem

class FakeOrderDraftStore(
    var items: List<OrderDraftItem> = emptyList(),
) : OrderDraftStore {
    var clearCalls = 0

    override suspend fun load(): List<OrderDraftItem> = items

    override suspend fun save(items: List<OrderDraftItem>) {
        this.items = items
    }

    override suspend fun clear() {
        clearCalls++
        items = emptyList()
    }
}
