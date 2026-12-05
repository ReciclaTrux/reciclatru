package pe.edu.upn.reciclatru.data.remote.api.orders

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

class OrdersApiIntegrationTest {

    private lateinit var mockWebServer: MockWebServer
    private lateinit var api: OrdersApi

    @Before
    fun setUp() {
        mockWebServer = MockWebServer()
        mockWebServer.start()

        api = Retrofit.Builder()
            .baseUrl(mockWebServer.url("/"))
            .addConverterFactory(GsonConverterFactory.create())
            .build()
            .create(OrdersApi::class.java)
    }

    @After
    fun tearDown() {
        mockWebServer.shutdown()
    }

    @Test
    fun `getOrder con respuesta 200 OK mapea correctamente el DTO`() = runTest {
        val jsonResponse = """
            {
                "crReferenceId": "REF-123",
                "servicingOrderInstanceRecord": {
                    "id": "order-001",
                    "status": "PUBLISHED",
                    "totalWeightKg": 15.5
                }
            }
        """.trimIndent()

        mockWebServer.enqueue(MockResponse().setResponseCode(200).setBody(jsonResponse))

        val result = api.getOrder("order-001")

        val recordedRequest = mockWebServer.takeRequest()
        assertEquals("/servicing-order/order-001/retrieval", recordedRequest.path)
        assertEquals("GET", recordedRequest.method)
        assertEquals("REF-123", result.crReferenceId)
        assertEquals("order-001", result.record?.id)
        assertEquals("PUBLISHED", result.record?.status)
        assertEquals(15.5, result.record?.totalWeightKg)
    }

    @Test
    fun `getOrder cuando el servidor responde 404 lanza HttpException`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(404)
                .setBody("""{"code":"ORDER_NOT_FOUND","message":"Pedido no encontrado"}""")
        )

        try {
            api.getOrder("inexistent-id")
            fail("Se esperaba HttpException 404")
        } catch (e: HttpException) {
            assertEquals(404, e.code())
        }
    }

    @Test
    fun `getOrder cuando el servidor responde 500 lanza HttpException`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(500)
                .setBody("""{"message":"Internal Server Error"}""")
        )

        try {
            api.getOrder("order-500")
            fail("Se esperaba HttpException 500")
        } catch (e: HttpException) {
            assertEquals(500, e.code())
        }
    }

    @Test
    fun `getOrder con JSON mal formado lanza excepcion de parseo`() = runTest {
        mockWebServer.enqueue(
            MockResponse()
                .setResponseCode(200)
                .setBody("{ esto_no_es_un_json_valido }")
        )

        try {
            api.getOrder("order-malformed")
            fail("Se esperaba excepción de parseo JSON")
        } catch (e: Exception) {
            val isJsonParseException = e is JsonSyntaxException || 
                    e is com.google.gson.stream.MalformedJsonException ||
                    e.cause is com.google.gson.stream.MalformedJsonException
            assert(isJsonParseException) { "Se esperaba excepción por JSON malformado pero fue ${e::class.java}" }
        }
    }
}
