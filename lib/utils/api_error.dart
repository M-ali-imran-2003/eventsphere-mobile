import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';

/// Turns any error into a short message that is safe to show in a SnackBar.
/// Backend errors come as { message: ... } or { detail: ... }.
String apiErrorMessage(Object error) {
  if (error is DioException) {
    // A 401 on any call except login means the session is gone (the refresh
    // also failed), and the app is already sending the user to the login screen.
    if (error.response?.statusCode == 401 &&
        error.requestOptions.path != ApiEndpoints.login) {
      return 'Your session expired. Please sign in again.';
    }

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