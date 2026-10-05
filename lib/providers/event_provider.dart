import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/event_model.dart';
import '../services/event_service.dart';
import 'core_providers.dart';

final eventServiceProvider = Provider<EventService>((ref) {
  return EventService(apiClient: ref.watch(apiClientProvider));
});

final eventListProvider = FutureProvider.autoDispose<List<EventModel>>((ref) {
  return ref.watch(eventServiceProvider).getEvents();
});

final eventDetailProvider =
    FutureProvider.autoDispose.family<EventModel, String>((ref, eventId) {
  return ref.watch(eventServiceProvider).getEventById(eventId);
});
