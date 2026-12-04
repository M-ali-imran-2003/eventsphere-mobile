import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/landing_page_model.dart';
import 'api_client.dart';

class LandingPageService {
  LandingPageService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  /// Returns null when the event has no landing page yet (backend answers 204).
  Future<LandingPageModel?> getLandingPage(String eventId) async {
    final response = await _dio.get(ApiEndpoints.landingPage(eventId));
    final data = response.data;
    if (response.statusCode == 204 || data is! Map) return null;
    return LandingPageModel.fromJson(Map<String, dynamic>.from(data));
  }
}