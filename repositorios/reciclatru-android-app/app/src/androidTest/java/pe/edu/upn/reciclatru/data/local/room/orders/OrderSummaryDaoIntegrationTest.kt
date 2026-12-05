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
class OrderSummaryDaoIntegrationTest {

    private lateinit var database: ReciclaTruDatabase
    private lateinit var dao: OrderSummaryDao

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        database = Room.inMemoryDatabaseBuilder(context, ReciclaTruDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        dao = database.orderSummaryDao()
    }

    @After
    fun tearDown() {
        database.close()
    }

    @Test
    fun insertAll_y_getAll_retorna_los_pedidos_ordenados_por_posicion() = runTest {
        val userId = "user-123"
        val tab = "Active"

        val entity1 = OrderSummaryEntity(
            userId = userId,
            tab = tab,
            id = "order-1",
            position = 0,
            status = "PUBLISHED",
            itemCount = 3,
            totalWeightKg = 10.0,
            acceptanceCount = 2,
            chosenRecyclerName = null,
            createdAtMillis = System.currentTimeMillis(),
            thumbnailUrl = null,
        )
        val entity2 = OrderSummaryEntity(
            userId = userId,
            tab = tab,
            id = "order-2",
            position = 1,
            status = "ACCEPTED",
            itemCount = 1,
            totalWeightKg = 5.0,
            acceptanceCount = 1,
            chosenRecyclerName = "Juan Reciclador",
            createdAtMillis = System.currentTimeMillis(),
            thumbnailUrl = "https://example.com/thumb.jpg",
        )

        dao.insertAll(listOf(entity1, entity2))

        val result = dao.getAll(userId, tab)

        assertEquals(2, result.size)
        assertEquals("order-1", result[0].id)
        assertEquals("order-2", result[1].id)
        assertEquals(0, result[0].position)
        assertEquals(1, result[1].position)
    }

    @Test
    fun replaceAll_reemplaza_los_registros_previos_para_el_usuario_y_pestana() = runTest {
        val userId = "user-123"
        val tab = "Active"

        val initial = OrderSummaryEntity(
            userId = userId,
            tab = tab,
            id = "order-old",
            position = 0,
            status = "PUBLISHED",
            itemCount = 1,
            totalWeightKg = 2.0,
            acceptanceCount = null,
            chosenRecyclerName = null,
            createdAtMillis = null,
            thumbnailUrl = null,
        )
        dao.insertAll(listOf(initial))

        val newEntity = OrderSummaryEntity(
            userId = userId,
            tab = tab,
            id = "order-new",
            position = 0,
            status = "COMPLETED",
            itemCount = 5,
            totalWeightKg = 20.0,
            acceptanceCount = null,
            chosenRecyclerName = null,
            createdAtMillis = null,
            thumbnailUrl = null,
        )

        dao.replaceAll(userId, tab, listOf(newEntity))

        val result = dao.getAll(userId, tab)
        assertEquals(1, result.size)
        assertEquals("order-new", result[0].id)
        assertEquals("COMPLETED", result[0].status)
    }

    @Test
    fun deleteAll_elimina_solo_los_registros_del_usuario_y_pestana_especifica() = runTest {
        val userId = "user-123"

        val activeOrder = OrderSummaryEntity(
            userId = userId,
            tab = "Active",
            id = "order-active",
            position = 0,
            status = "PUBLISHED",
            itemCount = 1,
            totalWeightKg = 2.0,
            acceptanceCount = null,
            chosenRecyclerName = null,
            createdAtMillis = null,
            thumbnailUrl = null,
        )
        val historyOrder = OrderSummaryEntity(
            userId = userId,
            tab = "History",
            id = "order-history",
            position = 0,
            status = "CANCELLED",
            itemCount = 1,
            totalWeightKg = 2.0,
            acceptanceCount = null,
            chosenRecyclerName = null,
            createdAtMillis = null,
            thumbnailUrl = null,
        )
        dao.insertAll(listOf(activeOrder, historyOrder))

        dao.deleteAll(userId, "Active")

        val activeResult = dao.getAll(userId, "Active")
        val historyResult = dao.getAll(userId, "History")

        assertTrue(activeResult.isEmpty())
        assertEquals(1, historyResult.size)
        assertEquals("order-history", historyResult[0].id)
    }
}
