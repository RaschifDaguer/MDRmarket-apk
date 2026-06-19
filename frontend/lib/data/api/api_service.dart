import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  final Dio _dio = Dio();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Url base para web y Android AVD:
    // - Web: http://127.0.0.1:8000/api/
    // - Android emulador: http://10.0.2.2:8000/api/
  final String _baseUrl = 'https://mdrmarket-docker-production.up.railway.app/api/';

  ApiService() {
    final BaseOptions options = BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );
    _dio.options = options;

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: 'auth_token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          debugPrint('Error en API: \\${e.response?.data ?? e.message}');
          return handler.next(e);
        },
      ),
    );
  }

  Dio get dio => _dio;
}
