import 'package:dio/dio.dart';

import 'api_client.dart';

class BotRepository {
  BotRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> health() async {
    final Response<dynamic> response =
        await _apiClient.dio.get('/api/bot/health');
    final dynamic data = response.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    return <String, dynamic>{
      'success': false,
      'status': 'error',
      'message': 'Respuesta de health invalida',
    };
  }

  Future<Map<String, dynamic>> sendMessage(
    String mensaje, {
    String? numeroRemitente,
  }) async {
    final Map<String, dynamic> payload = <String, dynamic>{
      'mensaje': mensaje,
    };
    if ((numeroRemitente ?? '').trim().isNotEmpty) {
      payload['numero_remitente'] = numeroRemitente!.trim();
    }

    final Response<dynamic> response =
        await _apiClient.dio.post('/api/bot/message', data: payload);
    final dynamic data = response.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    return <String, dynamic>{
      'success': false,
      'message': 'Respuesta del bot invalida',
    };
  }
}
