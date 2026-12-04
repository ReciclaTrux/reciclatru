# ReciclaTru Flutter: migración de funcionalidades

Este directorio contiene la capa `lib` migrada de Kotlin a Dart. Las pantallas están en `ui/view`; los componentes compartidos están en `ui/designsystem`. Se conserva MVVM con Riverpod, los contratos y casos de uso del dominio, Dio para API y `flutter_secure_storage` para guardar la sesión.

## Funciones incluidas

- Registro, inicio y cierre de sesión; restauración segura de sesión y último correo.
- Completar perfil, elegir punto de recojo, buscar direcciones y ver perfil.
- Publicar, editar, cancelar, consultar, marcar como recolectado y administrar fotos de pedidos.
- Explorar pedidos disponibles, aceptarlos y consultar los pedidos aceptados e historial.
- Caché local por `userId` de la primera página de pedidos y aceptaciones; borrador de materiales; hora de sincronización.
- Consulta del estado de salud del backend.

## Dependencias locales

El proyecto Flutter debe incluir `sqflite`, `path` y `shared_preferences` además de las dependencias que ya usa la aplicación, como `flutter_secure_storage`, Riverpod y Dio. La caché local no guarda contraseñas, datos de contacto, direcciones, coordenadas ni fotos.

La guía adjunta especifica el comportamiento del modo sin conexión. El cierre de sesión voluntario limpia las tablas; los errores 401/403 y de validación no activan la copia local. Las acciones que cambian pedidos siempre requieren conexión con el backend.
