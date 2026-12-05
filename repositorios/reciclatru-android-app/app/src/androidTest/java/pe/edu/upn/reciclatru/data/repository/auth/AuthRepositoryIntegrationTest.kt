package pe.edu.upn.reciclatru.data.repository.auth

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
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import pe.edu.upn.reciclatru.data.local.preferences.UserPreferencesStore
import pe.edu.upn.reciclatru.data.local.room.ReciclaTruDatabase
import pe.edu.upn.reciclatru.data.local.session.SessionStore
import pe.edu.upn.reciclatru.data.remote.api.auth.AuthApi
import pe.edu.upn.reciclatru.model.session.UserRole
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import java.io.File

@RunWith(AndroidJUnit4::class)
class AuthRepositoryIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var database: ReciclaTruDatabase
    private lateinit var sessionStore: SessionStore
    private lateinit var userPreferencesStore: UserPreferencesStore
    private lateinit var repository: AuthRepositoryImpl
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
            .create(AuthApi::class.java)

        database = Room.inMemoryDatabaseBuilder(context, ReciclaTruDatabase::class.java)
            .allowMainThreadQueries()
            .build()

        testDataStoreFile = context.preferencesDataStoreFile("test_auth_repository_prefs_${System.currentTimeMillis()}")
        val testDataStore = PreferenceDataStoreFactory.create(produceFile = { testDataStoreFile })
        val scope = CoroutineScope(Dispatchers.Unconfined + SupervisorJob())

        sessionStore = SessionStore(testDataStore, scope)
        userPreferencesStore = UserPreferencesStore(testDataStore)

        repository = AuthRepositoryImpl(
            api = api,
            sessionStore = sessionStore,
            userPreferences = userPreferencesStore,
            database = database,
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
    fun register_exitoso_envia_datos_al_backend() = runTest {
        val jsonResponse = """
            {
                "crReferenceId": "REF-REG-200",
                "partyDataManagementInstanceRecord": {
                    "id": "usr-new-123",
                    "email": "nuevo@reciclatru.pe",
                    "role": "NEIGHBOR",
                    "profileComplete": false
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(201).setBody(jsonResponse))

        repository.register(
            email = "nuevo@reciclatru.pe",
            password = "SecretPassword123",
            role = UserRole.Neighbor,
        )

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/party-data-management/initiation", recordedRequest.path)
        assertEquals("POST", recordedRequest.method)
    }

    @Test
    fun login_exitoso_guarda_la_sesion_y_el_ultimo_correo() = runTest {
        val jsonResponse = """
            {
                "crReferenceId": "usr-valido-77",
                "accessToken": "jwt-token-valido-123",
                "tokenType": "Bearer",
                "partyDataManagementInstanceRecord": {
                    "id": "usr-valido-77",
                    "email": "vecino@reciclatru.pe",
                    "role": "NEIGHBOR",
                    "profileComplete": true
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = repository.login("vecino@reciclatru.pe", "ClaveValida123")

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/party-authentication/initiation", recordedRequest.path)
        assertEquals("POST", recordedRequest.method)

        assertEquals("usr-valido-77", result.session.userId)
        assertEquals("jwt-token-valido-123", result.session.token)
        assertEquals(UserRole.Neighbor, result.session.role)
        assertTrue(result.profileComplete)

        // Verificar que la sesión quedó guardada en el SessionStore
        val activeSession = sessionStore.awaitSession()
        assertNotNull(activeSession)
        assertEquals("usr-valido-77", activeSession?.userId)

        // Verificar que se guardó el último correo ingresado
        val lastEmail = userPreferencesStore.getLastEmail()
        assertEquals("vecino@reciclatru.pe", lastEmail)
    }

    @Test
    fun logout_limpia_la_base_de_datos_y_la_sesion() = runTest {
        // Primero iniciar sesión
        val jsonResponse = """
            {
                "accessToken": "jwt-token-logout",
                "partyDataManagementInstanceRecord": {
                    "id": "usr-logout-1",
                    "email": "logout@reciclatru.pe",
                    "role": "NEIGHBOR"
                }
            }
        """.trimIndent()
        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))
        repository.login("logout@reciclatru.pe", "Pass123")

        assertNotNull(sessionStore.awaitSession())

        // Ejecutar logout
        repository.logout()

        val activeSession = sessionStore.awaitSession()
        assertNull(activeSession)
    }
}
