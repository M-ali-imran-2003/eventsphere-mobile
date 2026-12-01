import 'package:dio/dio.dart';

/// Turns any error into a short message that is safe to show in a SnackBar.
/// Backend errors come as { message: ... } or { detail: ... }.
String apiErrorMessage(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map) {
      final msg = data['message'] ?? data['detail'] ?? data['error'];
      if (msg != null) return msg.toString();
    }
    if (data is String && data.isNotEmpty) return data;
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return 'Cannot reach the server. Check your connection and API_BASE_URL.';
    }
    return 'Request failed (${error.response?.statusCode ?? 'no response'}).';
  }
  return error.toString();
}