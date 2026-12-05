package pe.edu.upn.reciclatru.data.remote.api.explore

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

class ExploreApiIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var api: ExploreApi

    @Before
    fun setUp() {
        mockWebServer = MockWebServer()
        mockWebServer.start()

        api = Retrofit.Builder()
            .baseUrl(mockWebServer.url("/"))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(ExploreApi::class.java)
    }

    @After
    fun tearDown() {
        mockWebServer.shutdown()
    }

    @Test
    fun `getAvailableOrders con respuesta 200 OK mapea correctamente el DTO`() = runTest {
        val jsonResponse = """
            {
                "items": [
                    {
                        "id": "ord-avail-1",
                        "zone": "Trujillo Centro",
                        "totalWeightKg": 18.0,
                        "approximateDistanceKm": 1.2
                    }
                ],
                "nextCursor": null
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = api.getAvailableOrders(latitude = -8.1116, longitude = -79.0286, limit = 20, cursor = null)

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/servicing-order/availability/retrieval?lat=-8.1116&lng=-79.0286&limit=20", recordedRequest.path)
        assertEquals("GET", recordedRequest.method)
        assertEquals(1, result.items?.size)
        assertEquals("ord-avail-1", result.items?.first()?.id)
        assertEquals("Trujillo Centro", result.items?.first()?.zone)
        assertEquals(18.0, result.items?.first()?.totalWeightKg)
    }

    @Test
    fun `acceptOrder cuando el servidor responde 404 lanza HttpException`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(404)
                .setBody("""{"code":"ORDER_NOT_FOUND","message":"Pedido no disponible para aceptar"}""")
        )

        try {
            api.acceptOrder("inexistent-order-id")
            fail("Se esperaba HttpException 404")
        } catch (e: HttpException) {
            assertEquals(404, e.code())
        }
    }

    @Test
    fun `getMyAcceptances cuando el servidor responde 500 lanza HttpException`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(500)
                .setBody("""{"message":"Internal Server Error"}""")
        )

        try {
            api.getMyAcceptances(tab = "active", limit = 20, cursor = null)
            fail("Se esperaba HttpException 500")
        } catch (e: HttpException) {
            assertEquals(500, e.code())
        }
    }

    @Test
    fun `getAvailableOrders con JSON mal formado lanza excepcion de parseo`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(200)
                .setBody("{ esto_es_un_json_invalido_explore }")
        )

        try {
            api.getAvailableOrders(latitude = null, longitude = null, limit = 10, cursor = null)
            fail("Se esperaba excepción por parseo JSON malformado")
        } catch (e: Exception) {
            val isJsonParseException = e is JsonSyntaxException ||
                    e is com.google.gson.stream.MalformedJsonException ||
                    e.cause is com.google.gson.stream.MalformedJsonException
            assert(isJsonParseException) { "Se esperaba excepción por JSON malformado pero fue ${e::class.java}" }
        }
    }
}
