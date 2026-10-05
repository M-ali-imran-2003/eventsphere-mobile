import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import '../config/env_config.dart';
import '../constants/app_constants.dart';
import 'storage_service.dart';

/// Single shared Dio instance for the whole app. Every *_service.dart
/// file takes this in via the constructor instead of creating its own
/// Dio — keeps base URL, timeouts, auth header, and logging consistent.
class ApiClient {
  ApiClient({StorageService? storageService})
      : _storage = storageService ?? StorageService() {
    dio = Dio(
      BaseOptions(
        baseUrl: EnvConfig.apiBaseUrl,
        connectTimeout: EnvConfig.connectTimeout,
        receiveTimeout: EnvConfig.receiveTimeout,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // Attach the stored JWT (if any) to every request.
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(AppConstants.storageAccessTokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        // TODO: on 401, clear the stored token and route back to login.
      ),
    );

    if (EnvConfig.enableApiLogging) {
      dio.interceptors.add(
        PrettyDioLogger(requestHeader: true, requestBody: true, responseBody: true, compact: true),
      );
    }
  }

  final StorageService _storage;
  late final Dio dio;
}
