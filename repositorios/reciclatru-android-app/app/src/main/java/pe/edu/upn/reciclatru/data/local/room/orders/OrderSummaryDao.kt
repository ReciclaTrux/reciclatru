package pe.edu.upn.reciclatru.data.local.room.orders

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction

@Dao
interface OrderSummaryDao {

    @Query("SELECT * FROM order_summaries WHERE userId = :userId AND tab = :tab ORDER BY position")
    suspend fun getAll(userId: String, tab: String): List<OrderSummaryEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAll(orders: List<OrderSummaryEntity>)

    @Query("DELETE FROM order_summaries WHERE userId = :userId AND tab = :tab")
    suspend fun deleteAll(userId: String, tab: String)

    @Transaction
    suspend fun replaceAll(userId: String, tab: String, orders: List<OrderSummaryEntity>) {
        deleteAll(userId, tab)
        insertAll(orders)
    }
}