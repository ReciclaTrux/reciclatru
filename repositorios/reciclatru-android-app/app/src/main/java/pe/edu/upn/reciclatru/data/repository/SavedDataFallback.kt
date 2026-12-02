package pe.edu.upn.reciclatru.data.repository

import pe.edu.upn.reciclatru.data.remote.NetworkErrorKind
import pe.edu.upn.reciclatru.data.remote.NetworkException

private val OfflineKinds = setOf(NetworkErrorKind.NoConnection, NetworkErrorKind.Timeout, NetworkErrorKind.Server)

fun Throwable.allowsSavedData(): Boolean = this is NetworkException && kind in OfflineKinds