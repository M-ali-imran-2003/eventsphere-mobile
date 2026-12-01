import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import 'core_providers.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    apiClient: ref.watch(apiClientProvider),
    storage: ref.watch(storageServiceProvider),
  );
});

/// Holds the logged-in organizer (or null).
final authControllerProvider =
AsyncNotifierProvider<AuthController, UserModel?>(AuthController.new);

class AuthController extends AsyncNotifier<UserModel?> {
  @override
  Future<UserModel?> build() {
    // If the token refresh fails anywhere in the app, go back to logged-out.
    ref.listen<int>(sessionExpiredProvider, (_, __) {
      state = const AsyncData(null);
    });
    return ref.read(authServiceProvider).restoreSession();
  }

  Future<void> login({required String username, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
          () => ref.read(authServiceProvider).login(username: username, password: password),
    );
  }

  Future<void> logout() async {
    await ref.read(authServiceProvider).logout();
    state = const AsyncData(null);
  }
}