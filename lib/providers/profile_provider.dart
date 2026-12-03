import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/profile_model.dart';
import '../services/profile_service.dart';
import 'core_providers.dart';

final profileServiceProvider = Provider<ProfileService>((ref) {
  return ProfileService(apiClient: ref.watch(apiClientProvider));
});

final profileProvider = FutureProvider.autoDispose<ProfileModel>((ref) {
  return ref.watch(profileServiceProvider).getProfile();
});