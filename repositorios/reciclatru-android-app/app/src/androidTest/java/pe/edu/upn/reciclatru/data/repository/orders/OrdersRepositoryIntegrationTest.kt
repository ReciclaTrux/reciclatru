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
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.runTest
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import pe.edu.upn.reciclatru.data.local.orders.PhotoCompressor
import pe.edu.upn.reciclatru.data.local.preferences.UserPreferencesStore
import pe.edu.upn.reciclatru.data.local.room.ReciclaTruDatabase
import pe.edu.upn.reciclatru.data.local.room.orders.OrderSummaryDao
import pe.edu.upn.reciclatru.data.local.session.SessionStore
import pe.edu.upn.reciclatru.data.remote.NetworkException
import pe.edu.upn.reciclatru.data.remote.api.orders.OrdersApi
import pe.edu.upn.reciclatru.model.orders.OrdersTab
import pe.edu.upn.reciclatru.model.session.Session
import pe.edu.upn.reciclatru.model.session.UserRole
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import java.io.File

@RunWith(AndroidJUnit4::class)
class OrdersRepositoryIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var database: ReciclaTruDatabase
    private lateinit var orderSummaryDao: OrderSummaryDao
    private lateinit var sessionStore: SessionStore
    private lateinit var userPreferencesStore: UserPreferencesStore
    private lateinit var repository: OrdersRepositoryImpl
    private lateinit var testDataStoreFile: File

    @Before
    fun setUp() = runTest {
        val context = ApplicationProvider.getApplicationContext<Context>()

        // 1. MockWebServer para API Retrofit real
        mockWebServer = MockWebServer()
        mockWebServer.start()

        val api = Retrofit.Builder()
            .baseUrl(mockWebServer.url("/"))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(OrdersApi::class.java)

        // 2. Room Database real en memoria
        database = Room.inMemoryDatabaseBuilder(context, ReciclaTruDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        orderSummaryDao = database.orderSummaryDao()

        // 3. DataStores reales en memoria para SessionStore y PreferencesStore
        testDataStoreFile = context.preferencesDataStoreFile("test_orders_repository_prefs_${System.currentTimeMillis()}")
        val testDataStore = PreferenceDataStoreFactory.create(
            produceFile = { testDataStoreFile }
        )
        val scope = CoroutineScope(Dispatchers.Unconfined + SupervisorJob())
        sessionStore = SessionStore(testDataStore, scope)
        userPreferencesStore = UserPreferencesStore(testDataStore)

        // Establecer una sesión activa en el DataStore de prueba
        kotlinx.coroutines.runBlocking(Dispatchers.IO) {
            sessionStore.save(
                Session(
                    userId = "user-vecino-1",
                    token = "jwt-token-123",
                    role = UserRole.Neighbor,
                )
            )
            kotlinx.coroutines.withTimeout(3000) {
                sessionStore.session.first { it != null }
            }
        }

        val photoCompressor = PhotoCompressor(context)

        repository = OrdersRepositoryImpl(
            api = api,
            photoCompressor = photoCompressor,
            orderSummaryDao = orderSummaryDao,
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
    fun getMyOrders_exitoso_obtiene_de_la_API_y_persiste_en_Room() = runTest {
        val jsonResponse = """
            {
                "items": [
                    {
                        "id": "ord-001",
                        "status": "PENDING",
                        "itemCount": 2,
                        "totalWeightKg": 8.5
                    }
                ],
                "nextCursor": null
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = repository.getMyOrders(OrdersTab.Active, cursor = null)

        assertEquals(1, result.items.size)
        assertEquals("ord-001", result.items[0].id)
        assertEquals(8.5, result.items[0].totalWeightKg, 0.01)

        // Verificar que se guardó en la BD Room
        val dbItems = orderSummaryDao.getAll("user-vecino-1", "Active")
        assertEquals(1, dbItems.size)
        assertEquals("ord-001", dbItems[0].id)
    }

    @Test
    fun getMyOrders_cuando_la_API_falla_devuelve_los_datos_en_cache_de_Room() = runTest {
        // 1. Primero llamada exitosa para poblar la BD Room y guardar la fecha de sincronización
        val successJson = """
            {
                "items": [
                    {
                        "id": "ord-cached-100",
                        "status": "PENDING",
                        "itemCount": 4,
                        "totalWeightKg": 12.0
                    }
                ]
            }
        """.trimIndent()
        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(successJson))
        repository.getMyOrders(OrdersTab.Active, cursor = null)

        // 2. Siguiente llamada: la API falla con error 500 (Server Error)
        mockWebServer.enqueue(MockResponse().setResponseCode(500).setBody("""{"message":"Error de servidor"}"""))

        // 3. Ejecutar getMyOrders: debe hacer fallback a la caché de Room
        val fallbackResult = repository.getMyOrders(OrdersTab.Active, cursor = null)

        assertEquals(1, fallbackResult.items.size)
        assertEquals("ord-cached-100", fallbackResult.items[0].id)
        assertNotNull(fallbackResult.savedAt)
    }

    @Test
    fun getMyOrders_cuando_la_API_falla_y_no_hay_cache_lanza_NetworkException() = runTest {
        // API falla con 500 sin datos previos en Room
        mockWebServer.enqueue(MockResponse().setResponseCode(500).setBody("""{"message":"Error de servidor"}"""))

        try {
            repository.getMyOrders(OrdersTab.Active, cursor = null)
            fail("Se esperaba NetworkException")
        } catch (e: NetworkException) {
            assertNotNull(e.message)
        }
    }
}
