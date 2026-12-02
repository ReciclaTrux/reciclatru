package pe.edu.upn.reciclatru.data.local.room.orders

import androidx.room.Entity
import pe.edu.upn.reciclatru.model.orders.OrderStatus
import pe.edu.upn.reciclatru.model.orders.OrderSummary
import pe.edu.upn.reciclatru.model.orders.OrdersTab
import java.time.Instant

@Entity(tableName = "order_summaries", primaryKeys = ["userId", "tab", "id"])
data class OrderSummaryEntity (
    val userId: String,
    val tab: String,
    val id: String,
    val position: Int,
    val status: String,
    val itemCount: Int,
    val totalWeightKg: Double,
    val acceptanceCount: Int?,
    val chosenRecyclerName: String?,
    val createdAtMillis: Long?,
    val thumbnailUrl: String?,
)

fun OrderSummaryEntity.toModel(): OrderSummary? {
    val orderStatus = OrderStatus.entries.firstOrNull { it.name == status } ?: return null
    return OrderSummary(
        id = id,
        status = orderStatus,
        itemCount = itemCount,
        totalWeightKg = totalWeightKg,
        acceptanceCount = acceptanceCount,
        chosenRecyclerName = chosenRecyclerName,
        createdAt = createdAtMillis?.let(Instant::ofEpochMilli),
        thumbnailUrl = thumbnailUrl,
    )
}
fun OrderSummary.toEntity(userId: String, tab: OrdersTab, position: Int): OrderSummaryEntity =
    OrderSummaryEntity(
        userId = userId,
        tab = tab.name,
        id = id,
        position = position,
        status = status.name,
        itemCount = itemCount,
        totalWeightKg = totalWeightKg,
        acceptanceCount = acceptanceCount,
        chosenRecyclerName = chosenRecyclerName,
        createdAtMillis = createdAt?.toEpochMilli(),
        thumbnailUrl = thumbnailUrl,
    )