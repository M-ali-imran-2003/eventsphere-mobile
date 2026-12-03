import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/profile_model.dart';
import 'api_client.dart';

class ProfileService {
  ProfileService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  Future<ProfileModel> getProfile() async {
    final response = await _dio.get(ApiEndpoints.profile);
    return ProfileModel.fromJson(response.data as Map<String, dynamic>);
  }
}