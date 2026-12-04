import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/landing_page_model.dart';
import '../services/landing_page_service.dart';
import 'core_providers.dart';

final landingPageServiceProvider = Provider<LandingPageService>((ref) {
  return LandingPageService(apiClient: ref.watch(apiClientProvider));
});

/// Landing page of one event (null = not set up yet).
final landingPageProvider =
FutureProvider.autoDispose.family<LandingPageModel?, String>((ref, eventId) {
  return ref.watch(landingPageServiceProvider).getLandingPage(eventId);
});