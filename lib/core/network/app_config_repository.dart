import 'package:dio/dio.dart';

import 'api_client.dart';

class AppConfigRepository {
  AppConfigRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> getConfig() async {
    final Response<dynamic> response = await _apiClient.dio.get('/api/config');
    final dynamic data = response.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    throw StateError('Formato de configuracion invalido');
  }

  Future<void> saveConfig(Map<String, dynamic> config) async {
    await _apiClient.dio.post('/api/config', data: config);
  }

  Future<Map<String, dynamic>> syncDrive() async {
    final Response<dynamic> response = await _apiClient.dio.post('/api/sync-drive');
    final dynamic data = response.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    return <String, dynamic>{
      'success': false,
      'message': 'Respuesta de sync invalida',
    };
  }
}
