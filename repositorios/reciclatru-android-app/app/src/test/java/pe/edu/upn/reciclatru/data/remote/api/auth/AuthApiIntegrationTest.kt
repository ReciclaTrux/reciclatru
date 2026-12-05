package pe.edu.upn.reciclatru.data.remote.api.auth

import com.google.gson.JsonSyntaxException
import kotlinx.coroutines.test.runTest
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import pe.edu.upn.reciclatru.data.remote.dto.auth.LoginRequestDto
import pe.edu.upn.reciclatru.data.remote.dto.auth.RegisterRequestDto
import retrofit2.HttpException
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory

class AuthApiIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var api: AuthApi

    @Before
    fun setUp() {
        mockWebServer = MockWebServer()
        mockWebServer.start()

        api = Retrofit.Builder()
            .baseUrl(mockWebServer.url("/"))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(AuthApi::class.java)
    }

    @After
    fun tearDown() {
        mockWebServer.shutdown()
    }

    @Test
    fun `register con datos validos responde 201 Created`() = runTest {
        val jsonResponse = """
            {
                "crReferenceId": "REF-REG-101",
                "partyDataManagementInstanceRecord": {
                    "id": "usr-nuevo-1",
                    "email": "nuevo.vecino@reciclatru.pe",
                    "role": "NEIGHBOR",
                    "profileComplete": false
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(201).setBody(jsonResponse))

        val request = RegisterRequestDto(
            email = "nuevo.vecino@reciclatru.pe",
            password = "Password123",
            role = "NEIGHBOR",
        )

        val result = api.register(request)

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/party-data-management/initiation", recordedRequest.path)
        assertEquals("POST", recordedRequest.method)
        assertEquals("REF-REG-101", result.crReferenceId)
        assertEquals("usr-nuevo-1", result.record?.id)
        assertEquals("nuevo.vecino@reciclatru.pe", result.record?.email)
    }

    @Test
    fun `register cuando el correo ya existe responde 409 Conflict`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(409)
                .setBody("""{"code":"EMAIL_CONFLICT","message":"El correo electrónico ya está registrado."}""")
        )

        try {
            api.register(RegisterRequestDto("existente@reciclatru.pe", "Pass123", "NEIGHBOR"))
            fail("Se esperaba HttpException 409")
        } catch (e: HttpException) {
            assertEquals(409, e.code())
        }
    }

    @Test
    fun `login con credenciales correctas responde 200 OK con el token de sesion`() = runTest {
        val jsonResponse = """
            {
                "crReferenceId": "REF-AUTH-200",
                "accessToken": "jwt-super-secret-token",
                "tokenType": "Bearer",
                "partyDataManagementInstanceRecord": {
                    "id": "usr-auth-55",
                    "email": "reciclador@reciclatru.pe",
                    "role": "RECYCLER",
                    "profileComplete": true
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = api.login(LoginRequestDto("reciclador@reciclatru.pe", "Password123"))

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/party-authentication/initiation", recordedRequest.path)
        assertEquals("POST", recordedRequest.method)
        assertEquals("jwt-super-secret-token", result.accessToken)
        assertEquals("usr-auth-55", result.record?.id)
        assertEquals("RECYCLER", result.record?.role)
    }

    @Test
    fun `login con clave incorrecta responde 401 Unauthorized`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(401)
                .setBody("""{"code":"INVALID_CREDENTIALS","message":"Correo o contraseña incorrectos."}""")
        )

        try {
            api.login(LoginRequestDto("vecino@reciclatru.pe", "ClaveErronea"))
            fail("Se esperaba HttpException 401")
        } catch (e: HttpException) {
            assertEquals(401, e.code())
        }
    }

    @Test
    fun `login cuando el servidor responde 500 lanza HttpException`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(500)
                .setBody("""{"message":"Internal Server Error"}""")
        )

        try {
            api.login(LoginRequestDto("test@reciclatru.pe", "Pass123"))
            fail("Se esperaba HttpException 500")
        } catch (e: HttpException) {
            assertEquals(500, e.code())
        }
    }

    @Test
    fun `login con JSON mal formado lanza excepcion de parseo`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(200)
                .setBody("{ esto_es_un_json_invalido_auth }")
        )

        try {
            api.login(LoginRequestDto("test@reciclatru.pe", "Pass123"))
            fail("Se esperaba excepción por parseo JSON malformado")
        } catch (e: Exception) {
            val isJsonParseException = e is JsonSyntaxException ||
                    e is com.google.gson.stream.MalformedJsonException ||
                    e.cause is com.google.gson.stream.MalformedJsonException
            assert(isJsonParseException) { "Se esperaba excepción por JSON malformado pero fue ${e::class.java}" }
        }
    }
}
