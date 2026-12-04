package pe.edu.upn.reciclatru.data.local.room.explore

import androidx.room.Entity
import pe.edu.upn.reciclatru.model.explore.AcceptanceLabel
import pe.edu.upn.reciclatru.model.explore.AcceptancesTab
import pe.edu.upn.reciclatru.model.explore.MyAcceptance
import java.time.Instant

@Entity(tableName = "my_acceptances", primaryKeys = ["userId", "tab", "orderId"])
data class MyAcceptanceEntity(
    val userId: String,
    val tab: String,
    val orderId: String,
    val position: Int,
    val label: String,
    val zone: String,
    val totalWeightKg: Double,
    val acceptedAtMillis: Long?,
)

fun MyAcceptanceEntity.toModel(): MyAcceptance? {
    val acceptanceLabel = AcceptanceLabel.entries.firstOrNull { it.name == label } ?: return null
    return MyAcceptance(
        orderId = orderId,
        label = acceptanceLabel,
        zone = zone,
        totalWeightKg = totalWeightKg,
        acceptedAt = acceptedAtMillis?.let(Instant::ofEpochMilli),
    )
}

fun MyAcceptance.toEntity(userId: String, tab: AcceptancesTab, position: Int): MyAcceptanceEntity =
    MyAcceptanceEntity(
        userId = userId,
        tab = tab.name,
        orderId = orderId,
        position = position,
        label = label.name,
        zone = zone,
        totalWeightKg = totalWeightKg,
        acceptedAtMillis = acceptedAt?.toEpochMilli(),
    )