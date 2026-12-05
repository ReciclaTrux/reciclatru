package pe.edu.upn.reciclatru.data.repository.orders

import android.content.Context
import androidx.datastore.preferences.core.PreferenceDataStoreFactory
import androidx.datastore.preferences.preferencesDataStoreFile
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.test.runTest
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import pe.edu.upn.reciclatru.data.local.orders.PhotoCompressor
import pe.edu.upn.reciclatru.data.local.preferences.UserPreferencesStore
import pe.edu.upn.reciclatru.data.local.room.ReciclaTruDatabase
import pe.edu.upn.reciclatru.data.local.session.SessionStore
import pe.edu.upn.reciclatru.data.remote.api.orders.OrdersApi
import pe.edu.upn.reciclatru.model.orders.OrderItem
import pe.edu.upn.reciclatru.model.orders.OrderStatus
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import java.io.File

@RunWith(AndroidJUnit4::class)
class OrdersActionsIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var database: ReciclaTruDatabase
    private lateinit var repository: OrdersRepositoryImpl
    private lateinit var testDataStoreFile: File

    @Before
    fun setUp() = runTest {
        val context = ApplicationProvider.getApplicationContext<Context>()

        mockWebServer = MockWebServer()
        mockWebServer.start()

        val api = Retrofit.Builder()
            .baseUrl(mockWebServer.url("/"))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(OrdersApi::class.java)

        database = Room.inMemoryDatabaseBuilder(context, ReciclaTruDatabase::class.java)
            .allowMainThreadQueries()
            .build()

        testDataStoreFile = context.preferencesDataStoreFile("test_orders_actions_prefs_${System.currentTimeMillis()}")
        val testDataStore = PreferenceDataStoreFactory.create(produceFile = { testDataStoreFile })
        val scope = CoroutineScope(Dispatchers.Unconfined + SupervisorJob())

        val sessionStore = SessionStore(testDataStore, scope)
        val userPreferencesStore = UserPreferencesStore(testDataStore)

        repository = OrdersRepositoryImpl(
            api = api,
            photoCompressor = PhotoCompressor(context),
            orderSummaryDao = database.orderSummaryDao(),
            sessionStore = sessionStore,
            userPreferences = userPreferencesStore,
            ioDispatcher = Dispatchers.Main,
        )
    }

    @After
    fun tearDown() {
        mockWebServer.shutdown()
        database.close()
        if (::testDataStoreFile.isInitialized && testDataStoreFile.exists()) {
            testDataStoreFile.delete()
        }
    }

    @Test
    fun cancelOrder_envia_peticion_PUT_y_retorna_pedido_cancelado() = runTest {
        val jsonResponse = """
            {
                "servicingOrderInstanceRecord": {
                    "id": "ord-to-cancel",
                    "status": "CANCELLED",
                    "totalWeightKg": 5.0
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = repository.cancelOrder("ord-to-cancel")

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/servicing-order/ord-to-cancel/termination", recordedRequest.path)
        assertEquals("PUT", recordedRequest.method)
        assertEquals("ord-to-cancel", result.id)
        assertEquals(OrderStatus.Cancelled, result.status)
    }

    @Test
    fun markCollected_envia_peticion_PUT_y_retorna_pedido_completado() = runTest {
        val jsonResponse = """
            {
                "servicingOrderInstanceRecord": {
                    "id": "ord-to-collect",
                    "status": "COLLECTED",
                    "totalWeightKg": 12.5
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = repository.markCollected("ord-to-collect")

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/servicing-order/ord-to-collect/fulfillment/execution", recordedRequest.path)
        assertEquals("PUT", recordedRequest.method)
        assertEquals("ord-to-collect", result.id)
        assertEquals(OrderStatus.Collected, result.status)
    }

    @Test
    fun updateOrder_envia_los_nuevos_items_al_backend() = runTest {
        val jsonResponse = """
            {
                "servicingOrderInstanceRecord": {
                    "id": "ord-to-update",
                    "status": "PENDING",
                    "totalWeightKg": 15.0
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val newItems = listOf(OrderItem("Vidrios", 15.0))
        val result = repository.updateOrder("ord-to-update", newItems)

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/servicing-order/ord-to-update/update", recordedRequest.path)
        assertEquals("PUT", recordedRequest.method)
        assertEquals("ord-to-update", result.id)
        assertEquals(15.0, result.totalWeightKg, 0.01)
    }

    @Test
    fun chooseRecycler_envia_el_reciclador_seleccionado_al_backend() = runTest {
        val jsonResponse = """
            {
                "servicingOrderInstanceRecord": {
                    "id": "ord-choose-rec",
                    "status": "CONFIRMED",
                    "chosenRecyclerName": "Pedro Reciclador",
                    "totalWeightKg": 20.0
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = repository.chooseRecycler("ord-choose-rec", "acc-pedro-123")

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/servicing-order/ord-choose-rec/confirmation/execution", recordedRequest.path)
        assertEquals("PUT", recordedRequest.method)
        assertEquals("ord-choose-rec", result.id)
        assertEquals("Pedro Reciclador", result.chosenRecyclerName)
    }

    @Test
    fun getAcceptances_obtiene_la_lista_de_recicladores_postulantes() = runTest {
        val jsonResponse = """
            {
                "items": [
                    {
                        "id": "acc-001",
                        "fullName": "Juan Pérez",
                        "phone": "987654321",
                        "acceptedAt": "2026-11-20T14:00:00Z"
                    }
                ]
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val acceptances = repository.getAcceptances("ord-with-acceptances")

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/servicing-order/ord-with-acceptances/acceptance/retrieval", recordedRequest.path)
        assertEquals("GET", recordedRequest.method)
        assertNotNull(acceptances)
        assertEquals(1, acceptances.size)
        assertEquals("acc-001", acceptances[0].id)
        assertEquals("Juan Pérez", acceptances[0].fullName)
    }
}
