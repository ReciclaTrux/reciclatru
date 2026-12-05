package pe.edu.upn.reciclatru.data.local.room.explore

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
class MyAcceptanceDaoIntegrationTest {

    private lateinit var database: ReciclaTruDatabase
    private lateinit var dao: MyAcceptanceDao

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        database = Room.inMemoryDatabaseBuilder(context, ReciclaTruDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        dao = database.myAcceptanceDao()
    }

    @After
    fun tearDown() {
        database.close()
    }

    @Test
    fun insertAll_y_getAll_retorna_las_aceptaciones_ordenadas_por_posicion() = runTest {
        val userId = "recycler-789"
        val tab = "Active"

        val entity1 = MyAcceptanceEntity(
            userId = userId,
            tab = tab,
            orderId = "order-acc-1",
            position = 0,
            label = "WaitingConfirmation",
            zone = "La Esperanza",
            totalWeightKg = 15.0,
            acceptedAtMillis = System.currentTimeMillis(),
        )
        val entity2 = MyAcceptanceEntity(
            userId = userId,
            tab = tab,
            orderId = "order-acc-2",
            position = 1,
            label = "AssignedToMe",
            zone = "Víctor Larco",
            totalWeightKg = 25.5,
            acceptedAtMillis = System.currentTimeMillis(),
        )

        dao.insertAll(listOf(entity1, entity2))

        val result = dao.getAll(userId, tab)

        assertEquals(2, result.size)
        assertEquals("order-acc-1", result[0].orderId)
        assertEquals("order-acc-2", result[1].orderId)
        assertEquals("WaitingConfirmation", result[0].label)
        assertEquals("AssignedToMe", result[1].label)
    }

    @Test
    fun replaceAll_reemplaza_las_aceptaciones_anteriores_del_usuario_y_pestana() = runTest {
        val userId = "recycler-789"
        val tab = "Active"

        val oldEntity = MyAcceptanceEntity(
            userId = userId,
            tab = tab,
            orderId = "order-old",
            position = 0,
            label = "WaitingConfirmation",
            zone = "El Porvenir",
            totalWeightKg = 5.0,
            acceptedAtMillis = null,
        )
        dao.insertAll(listOf(oldEntity))

        val newEntity = MyAcceptanceEntity(
            userId = userId,
            tab = tab,
            orderId = "order-new",
            position = 0,
            label = "Completed",
            zone = "Trujillo Centro",
            totalWeightKg = 12.0,
            acceptedAtMillis = null,
        )

        dao.replaceAll(userId, tab, listOf(newEntity))

        val result = dao.getAll(userId, tab)
        assertEquals(1, result.size)
        assertEquals("order-new", result[0].orderId)
        assertEquals("Completed", result[0].label)
    }

    @Test
    fun deleteAll_elimina_solo_las_aceptaciones_de_la_pestana_especificada() = runTest {
        val userId = "recycler-789"

        val activeItem = MyAcceptanceEntity(
            userId = userId,
            tab = "Active",
            orderId = "order-active",
            position = 0,
            label = "WaitingConfirmation",
            zone = "Trujillo Centro",
            totalWeightKg = 10.0,
            acceptedAtMillis = null,
        )
        val historyItem = MyAcceptanceEntity(
            userId = userId,
            tab = "History",
            orderId = "order-history",
            position = 0,
            label = "Completed",
            zone = "La Esperanza",
            totalWeightKg = 20.0,
            acceptedAtMillis = null,
        )
        dao.insertAll(listOf(activeItem, historyItem))

        dao.deleteAll(userId, "Active")

        val activeResult = dao.getAll(userId, "Active")
        val historyResult = dao.getAll(userId, "History")

        assertTrue(activeResult.isEmpty())
        assertEquals(1, historyResult.size)
        assertEquals("order-history", historyResult[0].orderId)
    }
}
