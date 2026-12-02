package pe.edu.upn.reciclatru.domain.repository.orders

import pe.edu.upn.reciclatru.model.orders.OrderDraftItem

interface OrderDraftStore {
    suspend fun load(): List<OrderDraftItem>
    suspend fun save(items: List<OrderDraftItem>)
    suspend fun clear()
}