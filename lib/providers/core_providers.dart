import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_client.dart';
import '../services/storage_service.dart';

/// App-wide singletons. Feature providers depend on these rather
/// than each constructing their own ApiClient/storage instance.
final storageServiceProvider = Provider<StorageService>((ref) => StorageService());

/// Bumped by ApiClient when the refresh token fails.
/// AuthController listens to it and logs the user out.
final sessionExpiredProvider = StateProvider<int>((ref) => 0);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    storageService: ref.watch(storageServiceProvider),
    onSessionExpired: () => ref.read(sessionExpiredProvider.notifier).state++,
  );
});