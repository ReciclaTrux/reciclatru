package pe.edu.upn.reciclatru.data.local.room.orders

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction

@Dao
interface OrderDraftDao {
    @Query("SELECT * FROM order_draft_items WHERE userId = :userId ORDER BY position")
    suspend fun getAll(userId: String): List<OrderDraftItemEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAll(items: List<OrderDraftItemEntity>)

    @Query("DELETE FROM order_draft_items WHERE userId = :userId")
    suspend fun deleteAll(userId: String)

    @Transaction
    suspend fun replaceAll(userId: String, items: List<OrderDraftItemEntity>) {
        deleteAll(userId)
        insertAll(items)
    }
}