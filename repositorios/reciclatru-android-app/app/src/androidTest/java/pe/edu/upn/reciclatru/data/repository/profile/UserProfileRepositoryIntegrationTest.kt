package pe.edu.upn.reciclatru.data.repository.profile

import androidx.test.ext.junit.runners.AndroidJUnit4
import kotlinx.coroutines.Dispatchers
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
import pe.edu.upn.reciclatru.data.remote.NetworkException
import pe.edu.upn.reciclatru.data.remote.api.profile.ProfileApi
import pe.edu.upn.reciclatru.model.profile.GeoPoint
import pe.edu.upn.reciclatru.model.profile.PickupLocation
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory

@RunWith(AndroidJUnit4::class)
class UserProfileRepositoryIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var userProfileRepository: UserProfileRepositoryImpl
    private lateinit var profileRepository: ProfileRepositoryImpl

    @Before
    fun setUp() {
        mockWebServer = MockWebServer()
        mockWebServer.start()

        val api = Retrofit.Builder()
            .baseUrl(mockWebServer.url("/"))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(ProfileApi::class.java)

        userProfileRepository = UserProfileRepositoryImpl(
            api = api,
            ioDispatcher = Dispatchers.Main,
        )

        profileRepository = ProfileRepositoryImpl(
            api = api,
            ioDispatcher = Dispatchers.Main,
        )
    }

    @After
    fun tearDown() {
        mockWebServer.shutdown()
    }

    @Test
    fun getProfile_exitoso_obtiene_los_datos_del_perfil_desde_la_API() = runTest {
        val jsonResponse = """
            {
                "partyDataManagementInstanceRecord": {
                    "id": "usr-vecino-10",
                    "email": "carlos.vecino@reciclatru.pe",
                    "role": "NEIGHBOR",
                    "fullName": "Carlos Mendoza",
                    "phone": "955443322",
                    "reference": "Cerca a la iglesia San Agustín",
                    "pickupPoint": {
                        "latitude": -8.1122,
                        "longitude": -79.0299,
                        "address": "Calle Independencia 600",
                        "district": "Trujillo"
                    },
                    "profileComplete": true
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val profile = userProfileRepository.getProfile()

        assertEquals("carlos.vecino@reciclatru.pe", profile.email)
        assertEquals("Carlos Mendoza", profile.fullName)
        assertEquals("955443322", profile.phone)
        assertEquals("Calle Independencia 600", profile.pickupAddress?.address)
    }

    @Test
    fun updateProfile_exitoso_envia_cambios_y_retorna_perfil_actualizado() = runTest {
        val jsonResponse = """
            {
                "partyDataManagementInstanceRecord": {
                    "id": "usr-vecino-10",
                    "email": "carlos.vecino@reciclatru.pe",
                    "role": "NEIGHBOR",
                    "fullName": "Carlos Alberto Mendoza",
                    "phone": "988776655",
                    "reference": "Portón azul",
                    "profileComplete": true
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val updated = userProfileRepository.updateProfile(
            fullName = "Carlos Alberto Mendoza",
            phone = "988776655",
            reference = "Portón azul",
        )

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/party-data-management/me/update", recordedRequest.path)
        assertEquals("PUT", recordedRequest.method)
        assertEquals("Carlos Alberto Mendoza", updated.fullName)
        assertEquals("988776655", updated.phone)
    }

    @Test
    fun savePickupLocation_exitoso_envia_ubicacion_al_backend_y_retorna_objeto() = runTest {
        val jsonResponse = """
            {
                "partyDataManagementInstanceRecord": {
                    "id": "usr-vecino-10",
                    "pickupPoint": {
                        "latitude": -8.1150,
                        "longitude": -79.0300,
                        "address": "Av. Mansiche 750",
                        "district": "Trujillo"
                    }
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val pickupLocation = PickupLocation(
            point = GeoPoint(latitude = -8.1150, longitude = -79.0300),
            address = "Av. Mansiche 750",
            district = "Trujillo",
            referenceNote = "Al lado del parque",
        )

        val result = profileRepository.savePickupLocation(pickupLocation)

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/location-data-management/me/pickup-point/update", recordedRequest.path)
        assertEquals("PUT", recordedRequest.method)
        assertEquals(-8.1150, result.point.latitude, 0.0001)
        assertEquals("Av. Mansiche 750", result.address)
    }

    @Test
    fun getProfile_cuando_la_API_falla_lanza_NetworkException() = runTest {
        mockWebServer.enqueue(MockResponse().setResponseCode(500).setBody("""{"message":"Error en servidor"}"""))

        try {
            userProfileRepository.getProfile()
            fail("Se esperaba NetworkException")
        } catch (e: NetworkException) {
            assertNotNull(e.message)
        }
    }
}
