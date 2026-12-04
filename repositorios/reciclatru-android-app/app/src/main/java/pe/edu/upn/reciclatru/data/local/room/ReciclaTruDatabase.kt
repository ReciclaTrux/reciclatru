package pe.edu.upn.reciclatru.data.local.room

import androidx.room.Database
import androidx.room.RoomDatabase
import pe.edu.upn.reciclatru.data.local.room.explore.MyAcceptanceDao
import pe.edu.upn.reciclatru.data.local.room.explore.MyAcceptanceEntity
import pe.edu.upn.reciclatru.data.local.room.orders.OrderDraftDao
import pe.edu.upn.reciclatru.data.local.room.orders.OrderDraftItemEntity
import pe.edu.upn.reciclatru.data.local.room.orders.OrderSummaryDao
import pe.edu.upn.reciclatru.data.local.room.orders.OrderSummaryEntity

@Database(
    entities = [OrderSummaryEntity::class, MyAcceptanceEntity::class, OrderDraftItemEntity::class],
    version = 1,
    exportSchema = false,
)
abstract class ReciclaTruDatabase : RoomDatabase() {
    abstract fun orderSummaryDao(): OrderSummaryDao
    abstract fun myAcceptanceDao(): MyAcceptanceDao
    abstract fun orderDraftDao(): OrderDraftDao
}