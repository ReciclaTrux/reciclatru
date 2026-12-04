/// Cliente API para verificar el estado de salud del servidor.
library;

import 'package:dio/dio.dart';
import '../../dto/health/health_dto.dart';

class HealthApi {
  const HealthApi(this._dio);
  final Dio _dio;

  Future<HealthDto> check() async {
    final response = await _dio.get('/health');
    return HealthDto.fromJson(Map<String, dynamic>.from(response.data as Map));
  }
}
