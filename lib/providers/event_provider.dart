import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/event_model.dart';
import '../services/event_service.dart';
import 'core_providers.dart';
import 'organization_provider.dart';

final eventServiceProvider = Provider<EventService>((ref) {
  return EventService(apiClient: ref.watch(apiClientProvider));
});

/// Events of the organizer's organization. Empty list if there is no organization.
final orgEventsProvider = FutureProvider.autoDispose<List<EventModel>>((ref) async {
  final org = await ref.watch(myOrganizationProvider.future);
  if (org == null) return [];
  return ref.watch(eventServiceProvider).getOrgEvents(org.id);
});

/// One event by id (used by the details screen).
final eventDetailProvider =
FutureProvider.autoDispose.family<EventModel, String>((ref, eventId) {
  return ref.watch(eventServiceProvider).getEventById(eventId);
});