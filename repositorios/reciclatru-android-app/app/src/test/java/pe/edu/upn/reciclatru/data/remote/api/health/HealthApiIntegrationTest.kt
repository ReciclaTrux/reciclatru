package pe.edu.upn.reciclatru.data.remote.api.health

import com.google.gson.JsonSyntaxException
import kotlinx.coroutines.test.runTest
import okhttp3.mockwebserver.MockResponse
import okhttp3.mockwebserver.MockWebServer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import retrofit2.HttpException
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory

class HealthApiIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var api: HealthApi

    @Before
    fun setUp() {
        mockWebServer = MockWebServer()
        mockWebServer.start()

        api = Retrofit.Builder()
            .baseUrl(mockWebServer.url("/"))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(HealthApi::class.java)
    }

    @After
    fun tearDown() {
        mockWebServer.shutdown()
    }

    @Test
    fun `check con respuesta 200 OK devuelve el estado del servicio`() = runTest {
        val jsonResponse = """
            {
                "status": "UP",
                "version": "1.0.0"
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = api.check()

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/health", recordedRequest.path)
        assertEquals("GET", recordedRequest.method)
        assertEquals("UP", result.status)
        assertEquals("1.0.0", result.version)
    }

    @Test
    fun `check cuando el servidor responde 500 lanza HttpException`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(500)
                .setBody("""{"message":"Backend service down"}""")
        )

        try {
            api.check()
            fail("Se esperaba HttpException 500")
        } catch (e: HttpException) {
            assertEquals(500, e.code())
        }
    }

    @Test
    fun `check con JSON mal formado lanza excepcion de parseo`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(200)
                .setBody("{ esto_es_un_json_invalido_health }")
        )

        try {
            api.check()
            fail("Se esperaba excepción por parseo JSON malformado")
        } catch (e: Exception) {
            val isJsonParseException = e is JsonSyntaxException ||
                    e is com.google.gson.stream.MalformedJsonException ||
                    e.cause is com.google.gson.stream.MalformedJsonException
            assert(isJsonParseException) { "Se esperaba excepción por JSON malformado pero fue ${e::class.java}" }
        }
    }
}
