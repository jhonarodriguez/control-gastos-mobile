import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  ApiClient()
      : dio = Dio(
          BaseOptions(
            baseUrl: _resolveBaseUrl(),
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 20),
            sendTimeout: const Duration(seconds: 20),
            headers: <String, String>{'Content-Type': 'application/json'},
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (DioException error, ErrorInterceptorHandler handler) {
          debugPrint(
              'API error: ${error.requestOptions.path} -> ${error.message}');
          handler.next(error);
        },
      ),
    );
  }

  final Dio dio;

  static String _resolveBaseUrl() {
    const String defined =
        String.fromEnvironment('API_BASE_URL', defaultValue: '');
    if (defined.trim().isNotEmpty) {
      return defined.trim();
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }
}
