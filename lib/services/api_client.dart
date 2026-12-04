import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import '../config/env_config.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_constants.dart';
import 'storage_service.dart';

/// Single shared Dio for the whole app. Adds the JWT to every request and
/// silently refreshes it when the backend answers 401.
class ApiClient {
  ApiClient({StorageService? storageService, this.onSessionExpired})
      : _storage = storageService ?? StorageService() {
    final options = BaseOptions(
      baseUrl: EnvConfig.apiBaseUrl,
      connectTimeout: EnvConfig.connectTimeout,
      receiveTimeout: EnvConfig.receiveTimeout,
      headers: {'Content-Type': 'application/json'},
    );

    dio = Dio(options);
    // No interceptors: used for the refresh call and for retrying a request.
    _plainDio = Dio(options);
    if (EnvConfig.enableApiLogging) {
      _plainDio.interceptors.add(
        PrettyDioLogger(requestHeader: false, requestBody: true, responseBody: true, compact: true),
      );
    }

    dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(AppConstants.storageAccessTokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final path = error.requestOptions.path;
          final isAuthCall = path == ApiEndpoints.login || path == ApiEndpoints.refresh;

          if (error.response?.statusCode != 401 || isAuthCall) {
            return handler.next(error);
          }

          final refreshed = await _tryRefresh();
          if (!refreshed) {
            await _storage.clearAll();
            onSessionExpired?.call();
            return handler.next(error);
          }

          final newToken = await _storage.read(AppConstants.storageAccessTokenKey);
          final retry = error.requestOptions;
          retry.headers['Authorization'] = 'Bearer $newToken';
          // A form that was already sent cannot be reused; send a fresh copy.
          final body = retry.data;
          if (body is FormData) retry.data = body.clone();
          try {
            final response = await _plainDio.fetch(retry);
            return handler.resolve(response);
          } on DioException catch (e) {
            return handler.next(e);
          }
        },
      ),
    );

    if (EnvConfig.enableApiLogging) {
      dio.interceptors.add(
        PrettyDioLogger(requestHeader: true, requestBody: true, responseBody: true, compact: true),
      );
    }
  }

  final StorageService _storage;

  /// Called when the refresh token also failed, so the app can log out.
  final VoidCallback? onSessionExpired;

  late final Dio dio;
  late final Dio _plainDio;

  Future<bool> _tryRefresh() async {
    final refreshToken = await _storage.read(AppConstants.storageRefreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      final response = await _plainDio.post(
        ApiEndpoints.refresh,
        data: {'refreshToken': refreshToken},
      );
      final data = response.data as Map<String, dynamic>;
      await _storage.write(AppConstants.storageAccessTokenKey, data['accessToken'] as String);
      await _storage.write(AppConstants.storageRefreshTokenKey, data['refreshToken'] as String);
      return true;
    } catch (_) {
      return false;
    }
  }
}