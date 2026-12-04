/// Implementación del repositorio de verificación del servidor.
library;

import 'package:dio/dio.dart';
import '../../remote/api/health/health_api.dart';
import '../../remote/network_exception.dart';
import '../../../domain/repository/health/health_repository.dart';

class HealthRepositoryImpl implements HealthRepository {
  HealthRepositoryImpl(Dio dio) : _api = HealthApi(dio);
  final HealthApi _api;

  @override
  Future<bool> isBackendUp() async => (await apiCall(_api.check)).status == 'UP';
}
