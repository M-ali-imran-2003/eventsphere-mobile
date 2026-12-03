import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/organization_model.dart';
import '../services/organization_service.dart';
import 'core_providers.dart';

final organizationServiceProvider = Provider<OrganizationService>((ref) {
  return OrganizationService(apiClient: ref.watch(apiClientProvider));
});

/// The organizer's organization (null if they have none yet).
final myOrganizationProvider = FutureProvider.autoDispose<OrganizationModel?>((ref) {
  return ref.watch(organizationServiceProvider).getMyOrganization();
});