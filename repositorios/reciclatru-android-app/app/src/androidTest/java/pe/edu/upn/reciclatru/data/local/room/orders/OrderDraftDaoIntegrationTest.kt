package pe.edu.upn.reciclatru.data.local.room.orders

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import pe.edu.upn.reciclatru.data.local.room.ReciclaTruDatabase

@RunWith(AndroidJUnit4::class)
class OrderDraftDaoIntegrationTest {

    private lateinit var database: ReciclaTruDatabase
    private lateinit var dao: OrderDraftDao

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        database = Room.inMemoryDatabaseBuilder(context, ReciclaTruDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        dao = database.orderDraftDao()
    }

    @After
    fun tearDown() {
        database.close()
    }

    @Test
    fun insertAll_y_getAll_retorna_los_borradores_de_pedido_ordenados_por_posicion() = runTest {
        val userId = "user-vecino-draft"

        val item1 = OrderDraftItemEntity(
            userId = userId,
            position = 0,
            description = "Botellas de plástico PET",
            weight = "5",
        )
        val item2 = OrderDraftItemEntity(
            userId = userId,
            position = 1,
            description = "Cartones y periódicos",
            weight = "10",
        )

        dao.insertAll(listOf(item1, item2))

        val result = dao.getAll(userId)

        assertEquals(2, result.size)
        assertEquals("Botellas de plástico PET", result[0].description)
        assertEquals("5", result[0].weight)
        assertEquals("Cartones y periódicos", result[1].description)
        assertEquals("10", result[1].weight)
    }

    @Test
    fun replaceAll_reemplaza_los_borradores_anteriores_del_usuario() = runTest {
        val userId = "user-vecino-draft"

        val oldItem = OrderDraftItemEntity(
            userId = userId,
            position = 0,
            description = "Papel de oficina",
            weight = "2",
        )
        dao.insertAll(listOf(oldItem))

        val newItem = OrderDraftItemEntity(
            userId = userId,
            position = 0,
            description = "Latas de aluminio",
            weight = "8",
        )

        dao.replaceAll(userId, listOf(newItem))

        val result = dao.getAll(userId)

        assertEquals(1, result.size)
        assertEquals("Latas de aluminio", result[0].description)
        assertEquals("8", result[0].weight)
    }

    @Test
    fun deleteAll_elimina_unicamente_los_borradores_del_usuario_especificado() = runTest {
        val user1 = "user-1"
        val user2 = "user-2"

        val draftUser1 = OrderDraftItemEntity(userId = user1, position = 0, description = "Vidrio", weight = "3")
        val draftUser2 = OrderDraftItemEntity(userId = user2, position = 0, description = "Chatarra", weight = "15")

        dao.insertAll(listOf(draftUser1, draftUser2))

        dao.deleteAll(user1)

        val resultUser1 = dao.getAll(user1)
        val resultUser2 = dao.getAll(user2)

        assertTrue(resultUser1.isEmpty())
        assertEquals(1, resultUser2.size)
        assertEquals("Chatarra", resultUser2[0].description)
    }
}
