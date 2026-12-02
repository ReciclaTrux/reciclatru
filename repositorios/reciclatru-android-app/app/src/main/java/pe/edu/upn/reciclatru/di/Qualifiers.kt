package pe.edu.upn.reciclatru.di

import javax.inject.Qualifier

/** Dispatcher para trabajo de entrada/salida (red, disco, Geocoder). */
@Qualifier
@Retention(AnnotationRetention.BINARY)
annotation class IoDispatcher

/** Alcance que vive lo mismo que la app, para flujos compartidos como la sesión. */
@Qualifier
@Retention(AnnotationRetention.BINARY)
annotation class ApplicationScope

@Qualifier
@Retention(AnnotationRetention.BINARY)
annotation class UserPreferences
