package pe.edu.upn.reciclatru.view.auth

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import androidx.test.ext.junit.runners.AndroidJUnit4
import dagger.hilt.android.testing.HiltAndroidRule
import dagger.hilt.android.testing.HiltAndroidTest
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import pe.edu.upn.reciclatru.HiltTestActivity
import pe.edu.upn.reciclatru.ui.designsystem.theme.RtTheme

@HiltAndroidTest
@RunWith(AndroidJUnit4::class)
class LoginScreenIntegrationTest {

    @get:Rule(order = 0)
    val hiltRule = HiltAndroidRule(this)

    @get:Rule(order = 1)
    val composeTestRule = createAndroidComposeRule<HiltTestActivity>()

    @Before
    fun setUp() {
        hiltRule.inject()
    }

    @Test
    fun loginContent_muestra_los_campos_y_botones_correctamente() {
        composeTestRule.setContent {
            RtTheme {
                LoginScreen(
                    onLoggedIn = {},
                    onGoToRegister = {},
                )
            }
        }

        composeTestRule.onNodeWithTag("input_correo").assertIsDisplayed()
        composeTestRule.onNodeWithTag("input_contrasena").assertIsDisplayed()
        composeTestRule.onNodeWithTag("btn_ingresar").assertIsDisplayed()
        composeTestRule.onNodeWithTag("btn_ir_a_registro").assertIsDisplayed()
    }

    @Test
    fun loginContent_al_hacer_click_en_ingresar_sin_datos_muestra_validacion() {
        composeTestRule.setContent {
            RtTheme {
                LoginScreen(
                    onLoggedIn = {},
                    onGoToRegister = {},
                )
            }
        }

        // Click en Ingresar sin escribir datos
        composeTestRule.onNodeWithTag("btn_ingresar").performClick()

        // Verificar mensajes de error por validación
        composeTestRule.onNodeWithText("Ingresa tu correo electrónico.").assertIsDisplayed()
        composeTestRule.onNodeWithText("Ingresa tu contraseña.").assertIsDisplayed()
    }

    @Test
    fun loginContent_al_escribir_correo_y_contrasena_actualiza_los_campos() {
        composeTestRule.setContent {
            RtTheme {
                LoginScreen(
                    onLoggedIn = {},
                    onGoToRegister = {},
                )
            }
        }

        val textInputs = composeTestRule.onAllNodes(androidx.compose.ui.test.hasSetTextAction())
        textInputs[0].performTextInput("vecino@reciclatru.pe")
        textInputs[1].performTextInput("Secret123")

        composeTestRule.waitForIdle()
        composeTestRule.onNodeWithText("vecino@reciclatru.pe").assertIsDisplayed()
    }

    @Test
    fun loginContent_al_hacer_click_en_registrate_llama_callback() {
        var goToRegisterCalled = false

        composeTestRule.setContent {
            RtTheme {
                LoginScreen(
                    onLoggedIn = {},
                    onGoToRegister = { goToRegisterCalled = true },
                )
            }
        }

        composeTestRule.onNodeWithTag("btn_ir_a_registro").performClick()

        assertTrue(goToRegisterCalled)
    }
}
