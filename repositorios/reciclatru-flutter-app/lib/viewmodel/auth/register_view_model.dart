import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/network_exception.dart';
import '../../di/auth_module.dart';
import '../../model/session/session.dart';
import 'register_ui_state.dart';

// ============================================================
// 1. PROVIDER DEL VIEWMODEL
// ============================================================

// Permite que la pantalla acceda al ViewModel y observe
// los cambios del estado del formulario de registro.
//
// autoDispose libera el estado cuando deja de utilizarse.
final registerViewModelProvider =
    NotifierProvider.autoDispose<RegisterViewModel, RegisterUiState>(
      RegisterViewModel.new,
    );

// ============================================================
// 2. CLASE VIEWMODEL DE REGISTRO
// ============================================================

// Controla las acciones, validaciones y el proceso de registro.
class RegisterViewModel extends Notifier<RegisterUiState> {
  // Inicializa el estado del formulario con sus valores por defecto.
  @override
  RegisterUiState build() => const RegisterUiState();

  // ==========================================================
  // 3. ACTUALIZACIÓN DE LOS CAMPOS DEL FORMULARIO
  // ==========================================================

  // Actualiza el correo cada vez que el usuario escribe.
  // También elimina los errores anteriores del correo.
  void onEmailChange(String value) {
    state = state.copyWith(
      email: value,
      clearEmailError: true,
      clearGeneralError: true,
    );
  }

  // Actualiza la contraseña cada vez que el usuario escribe.
  // También elimina los errores anteriores de la contraseña.
  void onPasswordChange(String value) {
    state = state.copyWith(
      password: value,
      clearPasswordError: true,
      clearGeneralError: true,
    );
  }

  // Permite mostrar u ocultar la contraseña.
  // Si es false cambia a true, y viceversa.
  void onTogglePasswordVisibility() {
    state = state.copyWith(passwordVisible: !state.passwordVisible);
  }

  // Guarda el rol seleccionado: vecino o reciclador.
  // También elimina los errores relacionados con el rol.
  void onRoleSelect(UserRole role) {
    state = state.copyWith(
      role: role,
      clearRoleError: true,
      clearGeneralError: true,
    );
  }

  // ==========================================================
  // 4. PROCESO DE REGISTRO
  // ==========================================================

  // Se ejecuta cuando el usuario presiona "Crear cuenta".
  // Es asíncrono porque realiza operaciones con el servidor.
  Future<void> onSubmit() async {
    // Evita ejecutar otro registro si ya existe uno en proceso.
    if (state.submitting) return;

    // --------------------------------------------------------
    // 4.1. VALIDACIÓN DEL CORREO
    // --------------------------------------------------------

    // Obtiene el correo y elimina los espacios de los extremos.
    final email = state.email.trim();

    // Verifica que el correo no esté vacío y tenga un
    // formato válido, utilizando una expresión regular.
    // Si es correcto, emailError será null.
    final emailError = email.isEmpty
        ? 'Ingresa tu correo electrónico.'
        : !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
        ? 'Ingresa un correo válido.'
        : null;

    // --------------------------------------------------------
    // 4.2. VALIDACIÓN DE LA CONTRASEÑA
    // --------------------------------------------------------

    // Verifica que la contraseña tenga al menos 8 caracteres.
    // Si cumple la condición, passwordError será null.
    final passwordError = state.password.length < 8
        ? 'Debe tener al menos 8 caracteres.'
        : null;

    // --------------------------------------------------------
    // 4.3. VALIDACIÓN DEL ROL
    // --------------------------------------------------------

    // Verifica que el usuario haya seleccionado un rol.
    // Si no seleccionó ninguno, genera un mensaje de error.
    final roleError = state.role == null
        ? 'Elige cómo usarás ReciclaTru.'
        : null;

    // --------------------------------------------------------
    // 4.4. MOSTRAR ERRORES DEL FORMULARIO
    // --------------------------------------------------------

    // Si existe al menos un error, actualiza el estado
    // para que la pantalla pueda mostrar los mensajes.
    if (emailError != null || passwordError != null || roleError != null) {
      state = state.copyWith(
        emailError: emailError,
        clearEmailError: emailError == null,

        passwordError: passwordError,
        clearPasswordError: passwordError == null,

        roleError: roleError,
        clearRoleError: roleError == null,

        clearGeneralError: true,
      );

      // Detiene el registro para no enviar datos incorrectos
      // al servidor.
      return;
    }

    // --------------------------------------------------------
    // 4.5. PREPARAR LOS DATOS DEL REGISTRO
    // --------------------------------------------------------

    // Obtiene el rol seleccionado.
    // El signo ! indica que el rol no es nulo,
    // porque ya fue validado anteriormente.
    final role = state.role!;

    // Obtiene la contraseña ingresada.
    final password = state.password;

    // Comprueba si la cuenta ya fue creada anteriormente.
    // Sirve para evitar repetir el registro si falla el login.
    final wasCreated = state.accountCreated;

    // Indica que el registro está en proceso.
    // La pantalla puede utilizar este estado para mostrar
    // un indicador de carga y deshabilitar el botón.
    state = state.copyWith(submitting: true, clearGeneralError: true);

    // --------------------------------------------------------
    // 4.6. REGISTRAR LA CUENTA
    // --------------------------------------------------------

    // try permite ejecutar operaciones que podrían generar
    // errores durante la comunicación con el servidor.
    try {
      // Solo registra al usuario si la cuenta todavía
      // no fue creada durante este flujo.
      if (!wasCreated) {
        // Obtiene el caso de uso de registro desde auth_module.
        // Envía el correo, la contraseña y el rol.
        //
        // role.apiValue convierte el rol al formato de la API:
        // NEIGHBOR o RECYCLER.
        //
        // await espera a que termine la operación de registro.
        await ref
            .read(registerUseCaseProvider)
            .call(email, password, role.apiValue);

        // Si el registro termina correctamente,
        // indica que la cuenta ya fue creada.
        state = state.copyWith(accountCreated: true);
      }

      // ------------------------------------------------------
      // 4.7. INICIAR SESIÓN AUTOMÁTICAMENTE
      // ------------------------------------------------------

      // Después de crear la cuenta, obtiene el caso de uso
      // de login y realiza la autenticación automática.
      //
      // El usuario no necesita ingresar nuevamente
      // su correo y contraseña.
      final result = await ref.read(loginUseCaseProvider).call(email, password);

      // Finaliza el procesamiento y guarda en el estado
      // el rol obtenido del resultado de autenticación.
      state = state.copyWith(
        submitting: false,
        registeredRole: result.session.role,
      );

      // --------------------------------------------------------
      // 5. MANEJO DE ERRORES
      // --------------------------------------------------------

      // Captura los errores producidos durante el registro
      // o el inicio de sesión automático.
    } catch (error) {
      // Comprueba si el error pertenece a NetworkException.
      // Si no pertenece a ese tipo, network será null.
      final network = error is NetworkException ? error : null;

      // ------------------------------------------------------
      // 5.1. CORREO YA REGISTRADO
      // ------------------------------------------------------

      // Si el error es un conflicto y la cuenta no estaba
      // marcada como creada al comenzar el proceso,
      // muestra un mensaje en el campo del correo.
      if (network?.kind == NetworkErrorKind.conflict && !wasCreated) {
        state = state.copyWith(
          submitting: false,
          emailError: 'Ya existe una cuenta con este correo',
        );

        // ------------------------------------------------------
        // 5.2. DEMASIADOS INTENTOS
        // ------------------------------------------------------

        // El código HTTP 429 indica que se realizaron
        // demasiadas solicitudes al servidor.
      } else if (network?.statusCode == 429) {
        state = state.copyWith(
          submitting: false,
          generalError: 'Hiciste muchos intentos. Espera un momento e inténtalo de nuevo.',
        );

        // ------------------------------------------------------
        // 5.3. CUENTA CREADA, PERO LOGIN FALLIDO
        // ------------------------------------------------------

        // Si la cuenta ya fue creada, pero ocurrió un error
        // al iniciar sesión, permite reintentar el ingreso
        // sin registrar nuevamente al usuario.
      } else if (state.accountCreated) {
        state = state.copyWith(
          submitting: false,
          generalError: 'Tu cuenta se creó, pero no pudimos ingresar. Toca Crear cuenta para intentarlo de nuevo.',
        );

        // ------------------------------------------------------
        // 5.4. OTROS ERRORES
        // ------------------------------------------------------

        // Para cualquier otro error, utiliza toUserMessage()
        // para obtener un mensaje comprensible para el usuario.
      } else {
        state = state.copyWith(
          submitting: false,
          generalError: toUserMessage(error),
        );
      }
    }
  }
}
