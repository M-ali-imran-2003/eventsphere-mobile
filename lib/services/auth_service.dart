import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_constants.dart';
import '../models/user_model.dart';
import 'api_client.dart';
import 'storage_service.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({required ApiClient apiClient, required StorageService storage})
      : _dio = apiClient.dio,
        _storage = storage;

  final Dio _dio;
  final StorageService _storage;

  /// [username] can be the username or the email, the backend accepts both.
  Future<UserModel> login({required String username, required String password}) async {
    final response = await _dio.post(
      ApiEndpoints.login,
      data: {'username': username, 'password': password},
    );
    final user = UserModel.fromJson(response.data as Map<String, dynamic>);

    if (!user.isOrganizer) {
      throw AuthException('This app is for organizers only. Please use an organizer account.');
    }

    await _storage.write(AppConstants.storageAccessTokenKey, user.accessToken);
    await _storage.write(AppConstants.storageRefreshTokenKey, user.refreshToken);
    await _storage.write(AppConstants.storageUserRoleKey, user.role);
    return user;
  }

  /// Called on app start: if tokens are saved, the user stays logged in.
  Future<UserModel?> restoreSession() async {
    final access = await _storage.read(AppConstants.storageAccessTokenKey);
    final refresh = await _storage.read(AppConstants.storageRefreshTokenKey);
    final role = await _storage.read(AppConstants.storageUserRoleKey);
    if (access == null || refresh == null || role != 'ORGANIZER') return null;
    return UserModel(role: role!, accessToken: access, refreshToken: refresh);
  }

  /// Organizers sign up on the web panel for now (backend signup is a
  /// 3-step OTP flow). Kept so register_screen.dart still compiles.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    throw AuthException('Please register on the web panel, then sign in here.');
  }

  Future<void> logout() async {
    try {
      await _dio.post(ApiEndpoints.logout);
    } catch (_) {
      // Even if the server call fails, clear the phone.
    }
    await _storage.clearAll();
  }
}