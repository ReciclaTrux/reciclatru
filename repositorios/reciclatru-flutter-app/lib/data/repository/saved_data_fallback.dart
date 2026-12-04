/// Criterios para determinar si un error de red permite retornar datos guardados.
library;

import '../remote/network_exception.dart';

bool allowsSavedData(Object error) =>
    error is NetworkException &&
    const {
      NetworkErrorKind.noConnection,
      NetworkErrorKind.timeout,
      NetworkErrorKind.server,
      NetworkErrorKind.serverError,
    }.contains(error.kind);
