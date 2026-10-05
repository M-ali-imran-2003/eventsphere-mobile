import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_constants.dart';
import '../models/user_model.dart';
import 'api_client.dart';
import 'storage_service.dart';

/// Talks to the backend for login/register and saves the resulting
/// token. Screens/providers call this — never call Dio directly from
/// a screen.
class AuthService {
  AuthService({required ApiClient apiClient, required StorageService storage})
      : _dio = apiClient.dio,
        _storage = storage;

  final Dio _dio;
  final StorageService _storage;

  Future<UserModel> login({required String email, required String password}) async {
    final response = await _dio.post(
      ApiEndpoints.login,
      data: {'email': email, 'password': password},
    );
    final user = UserModel.fromJson(response.data as Map<String, dynamic>);
    await _storage.write(AppConstants.storageAccessTokenKey, user.token);
    await _storage.write(AppConstants.storageUserRoleKey, user.role);
    return user;
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.register,
      data: {'name': name, 'email': email, 'password': password},
    );
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> logout() => _storage.clearAll();
}
