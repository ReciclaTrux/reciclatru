package pe.edu.upn.reciclatru.data.local.room.explore

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction

@Dao
interface MyAcceptanceDao {
    @Query("SELECT * FROM my_acceptances WHERE userId = :userId AND tab = :tab ORDER BY position")
    suspend fun getAll(userId: String, tab: String): List<MyAcceptanceEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAll(acceptances: List<MyAcceptanceEntity>)

    @Query("DELETE FROM my_acceptances WHERE userId = :userId AND tab = :tab")
    suspend fun deleteAll(userId: String, tab: String)

    @Transaction
    suspend fun replaceAll(userId: String, tab: String, acceptances: List<MyAcceptanceEntity>) {
        deleteAll(userId, tab)
        insertAll(acceptances)
    }
}