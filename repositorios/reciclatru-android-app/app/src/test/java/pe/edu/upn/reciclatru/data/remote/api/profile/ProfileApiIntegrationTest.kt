package pe.edu.upn.reciclatru.data.remote.api.profile

import com.google.gson.JsonSyntaxException
import kotlinx.coroutines.test.runTest
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import pe.edu.upn.reciclatru.data.remote.dto.profile.PickupPointRequestDto
import pe.edu.upn.reciclatru.data.remote.dto.profile.ProfileUpdateRequestDto
import retrofit2.HttpException
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory

class ProfileApiIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var api: ProfileApi

    @Before
    fun setUp() {
        mockWebServer = MockWebServer()
        mockWebServer.start()

        api = Retrofit.Builder()
            .baseUrl(mockWebServer.url("/"))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(ProfileApi::class.java)
    }

    @After
    fun tearDown() {
        mockWebServer.shutdown()
    }

    @Test
    fun `getProfile con respuesta 200 OK mapea correctamente los datos del usuario`() = runTest {
        val jsonResponse = """
            {
                "crReferenceId": "REF-PROF-100",
                "partyDataManagementInstanceRecord": {
                    "id": "usr-vecino-99",
                    "email": "rosa.vecina@reciclatru.pe",
                    "role": "NEIGHBOR",
                    "fullName": "Rosa Carranza",
                    "phone": "987654321",
                    "reference": "Frente a la plaza principal",
                    "pickupPoint": {
                        "latitude": -8.1116,
                        "longitude": -79.0286,
                        "address": "Av. España 450",
                        "district": "Trujillo"
                    },
                    "profileComplete": true
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = api.getProfile()

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/party-data-management/me/retrieval", recordedRequest.path)
        assertEquals("GET", recordedRequest.method)
        assertEquals("REF-PROF-100", result.crReferenceId)
        assertEquals("usr-vecino-99", result.record?.id)
        assertEquals("Rosa Carranza", result.record?.fullName)
        assertEquals("987654321", result.record?.phone)
        assertEquals("Av. España 450", result.record?.pickupPoint?.address)
    }

    @Test
    fun `updateProfile con datos validos envia la peticion PUT y retorna el perfil actualizado`() = runTest {
        val jsonResponse = """
            {
                "partyDataManagementInstanceRecord": {
                    "id": "usr-vecino-99",
                    "fullName": "Rosa Maria Carranza",
                    "phone": "912345678",
                    "reference": "Casa de 2 pisos color verde"
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val request = ProfileUpdateRequestDto(
            fullName = "Rosa Maria Carranza",
            phone = "912345678",
            reference = "Casa de 2 pisos color verde",
        )

        val result = api.updateProfile(request)

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/party-data-management/me/update", recordedRequest.path)
        assertEquals("PUT", recordedRequest.method)
        assertEquals("Rosa Maria Carranza", result.record?.fullName)
        assertEquals("912345678", result.record?.phone)
    }

    @Test
    fun `updatePickupPoint envia las coordenadas y direccion al backend`() = runTest {
        val jsonResponse = """
            {
                "partyDataManagementInstanceRecord": {
                    "id": "usr-vecino-99",
                    "pickupPoint": {
                        "latitude": -8.1234,
                        "longitude": -79.0456,
                        "address": "Calle Los Cedros 123",
                        "district": "Víctor Larco"
                    }
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val request = PickupPointRequestDto(
            latitude = -8.1234,
            longitude = -79.0456,
            address = "Calle Los Cedros 123",
            district = "Víctor Larco",
        )

        val result = api.updatePickupPoint(request)

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/location-data-management/me/pickup-point/update", recordedRequest.path)
        assertEquals("PUT", recordedRequest.method)
        assertEquals(-8.1234, result.record?.pickupPoint?.latitude)
        assertEquals("Calle Los Cedros 123", result.record?.pickupPoint?.address)
    }

    @Test
    fun `getProfile cuando el servidor responde 401 Unauthorized lanza HttpException`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(401)
                .setBody("""{"code":"UNAUTHORIZED","message":"Sesión expirada"}""")
        )

        try {
            api.getProfile()
            fail("Se esperaba HttpException 401")
        } catch (e: HttpException) {
            assertEquals(401, e.code())
        }
    }

    @Test
    fun `updateProfile cuando el servidor responde 500 lanza HttpException`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(500)
                .setBody("""{"message":"Internal Server Error"}""")
        )

        try {
            api.updateProfile(ProfileUpdateRequestDto("Test", "900000000"))
            fail("Se esperaba HttpException 500")
        } catch (e: HttpException) {
            assertEquals(500, e.code())
        }
    }

    @Test
    fun `getProfile con JSON mal formado lanza excepcion de parseo`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(200)
                .setBody("{ esto_es_un_json_invalido_perfil }")
        )

        try {
            api.getProfile()
            fail("Se esperaba excepción por parseo JSON malformado")
        } catch (e: Exception) {
            val isJsonParseException = e is JsonSyntaxException ||
                    e is com.google.gson.stream.MalformedJsonException ||
                    e.cause is com.google.gson.stream.MalformedJsonException
            assert(isJsonParseException) { "Se esperaba excepción por JSON malformado pero fue ${e::class.java}" }
        }
    }
}
