import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/organization_model.dart';
import 'api_client.dart';

class OrganizationService {
  OrganizationService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  /// Returns null when the account has no organization yet.
  Future<OrganizationModel?> getMyOrganization() async {
    final response = await _dio.get(ApiEndpoints.myOrg);
    final data = response.data;
    if (data is Map<String, dynamic>) return OrganizationModel.fromJson(data);
    return null;
  }
}