package pe.edu.upn.reciclatru.data.repository.explore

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
import pe.edu.upn.reciclatru.data.local.preferences.UserPreferencesStore
import pe.edu.upn.reciclatru.data.local.room.ReciclaTruDatabase
import pe.edu.upn.reciclatru.data.local.room.explore.MyAcceptanceDao
import pe.edu.upn.reciclatru.data.local.session.SessionStore
import pe.edu.upn.reciclatru.data.remote.NetworkException
import pe.edu.upn.reciclatru.data.remote.api.explore.ExploreApi
import pe.edu.upn.reciclatru.model.explore.AcceptancesTab
import pe.edu.upn.reciclatru.model.session.Session
import pe.edu.upn.reciclatru.model.session.UserRole
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import java.io.File

@RunWith(AndroidJUnit4::class)
class MyAcceptancesRepositoryIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var database: ReciclaTruDatabase
    private lateinit var myAcceptanceDao: MyAcceptanceDao
    private lateinit var sessionStore: SessionStore
    private lateinit var userPreferencesStore: UserPreferencesStore
    private lateinit var repository: MyAcceptancesRepositoryImpl
    private lateinit var testDataStoreFile: File

    @Before
    fun setUp() = runTest {
        val context = ApplicationProvider.getApplicationContext<Context>()

        // 1. MockWebServer para API Retrofit real de Explore
        mockWebServer = MockWebServer()
        mockWebServer.start()

        val api = Retrofit.Builder()
            .baseUrl(mockWebServer.url("/"))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(ExploreApi::class.java)

        // 2. Room Database real en memoria
        database = Room.inMemoryDatabaseBuilder(context, ReciclaTruDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        myAcceptanceDao = database.myAcceptanceDao()

        // 3. DataStores reales en memoria para SessionStore y PreferencesStore
        testDataStoreFile = context.preferencesDataStoreFile("test_explore_repository_prefs_${System.currentTimeMillis()}")
        val testDataStore = PreferenceDataStoreFactory.create(produceFile = { testDataStoreFile })
        val scope = CoroutineScope(Dispatchers.Unconfined + SupervisorJob())
        sessionStore = SessionStore(testDataStore, scope)
        userPreferencesStore = UserPreferencesStore(testDataStore)

        // Guardar sesión activa como reciclador
        kotlinx.coroutines.runBlocking(Dispatchers.IO) {
            sessionStore.save(
                Session(
                    userId = "user-recycler-1",
                    token = "jwt-recycler-token-456",
                    role = UserRole.Recycler,
                )
            )
            kotlinx.coroutines.withTimeout(3000) {
                sessionStore.session.first { it != null }
            }
        }

        repository = MyAcceptancesRepositoryImpl(
            api = api,
            myAcceptanceDao = myAcceptanceDao,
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
    fun getMyAcceptances_exitoso_obtiene_de_la_API_y_persiste_en_Room() = runTest {
        val jsonResponse = """
            {
                "items": [
                    {
                        "orderId": "ord-accepted-55",
                        "acceptanceLabel": "AWAITING_CONFIRMATION",
                        "zone": "Trujillo Centro",
                        "totalWeightKg": 14.0,
                        "acceptedAt": "2026-11-20T10:00:00Z"
                    }
                ],
                "nextCursor": null
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = repository.getMyAcceptances(AcceptancesTab.Active, cursor = null)

        assertEquals(1, result.items.size)
        assertEquals("ord-accepted-55", result.items[0].orderId)
        assertEquals(14.0, result.items[0].totalWeightKg, 0.01)

        // Verificar persistencia en tabla my_acceptances de Room DB
        val dbItems = myAcceptanceDao.getAll("user-recycler-1", "Active")
        assertEquals(1, dbItems.size)
        assertEquals("ord-accepted-55", dbItems[0].orderId)
        assertEquals("AwaitingConfirmation", dbItems[0].label)
    }

    @Test
    fun getMyAcceptances_cuando_la_API_falla_devuelve_los_datos_en_cache_de_Room() = runTest {
        // 1. Carga inicial exitosa para llenar la caché de Room
        val successJson = """
            {
                "items": [
                    {
                        "orderId": "ord-cached-77",
                        "acceptanceLabel": "CHOSEN",
                        "zone": "La Esperanza",
                        "totalWeightKg": 30.0,
                        "acceptedAt": "2026-11-21T08:30:00Z"
                    }
                ]
            }
        """.trimIndent()
        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(successJson))
        repository.getMyAcceptances(AcceptancesTab.Active, cursor = null)

        // 2. Simular fallo 500 del servidor
        mockWebServer.enqueue(MockResponse().setResponseCode(500).setBody("""{"message":"Error en servidor de exploracion"}"""))

        // 3. Ejecutar getMyAcceptances: responde utilizando la caché de Room
        val fallbackResult = repository.getMyAcceptances(AcceptancesTab.Active, cursor = null)

        assertEquals(1, fallbackResult.items.size)
        assertEquals("ord-cached-77", fallbackResult.items[0].orderId)
        assertNotNull(fallbackResult.savedAt)
    }

    @Test
    fun getMyAcceptances_cuando_la_API_falla_y_no_hay_cache_lanza_NetworkException() = runTest {
        mockWebServer.enqueue(MockResponse().setResponseCode(500).setBody("""{"message":"Server error sin cache"}"""))

        try {
            repository.getMyAcceptances(AcceptancesTab.Active, cursor = null)
            fail("Se esperaba NetworkException")
        } catch (e: NetworkException) {
            assertNotNull(e.message)
        }
    }
}
