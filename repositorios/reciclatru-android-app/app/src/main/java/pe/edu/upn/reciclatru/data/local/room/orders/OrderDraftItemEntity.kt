package pe.edu.upn.reciclatru.data.local.room.orders

import androidx.room.Entity
import pe.edu.upn.reciclatru.model.orders.OrderDraftItem

@Entity(tableName = "order_draft_items", primaryKeys = ["userId", "position"])
data class OrderDraftItemEntity(
    val userId: String,
    val position: Int,
    val description: String,
    val weight: String,
)

fun OrderDraftItemEntity.toModel(): OrderDraftItem =
    OrderDraftItem(description = description, weight = weight)

fun OrderDraftItem.toEntity(userId: String, position: Int): OrderDraftItemEntity =
    OrderDraftItemEntity(userId = userId, position = position, description = description, weight = weight)
