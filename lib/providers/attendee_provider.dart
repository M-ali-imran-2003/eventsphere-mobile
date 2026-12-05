import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/attendee_ticket_model.dart';
import '../services/attendee_service.dart';
import 'core_providers.dart';

final attendeeServiceProvider = Provider<AttendeeService>((ref) {
  return AttendeeService(apiClient: ref.watch(apiClientProvider));
});

/// Tickets (attendees) of one event (by event id).
final eventAttendeesProvider =
FutureProvider.autoDispose.family<List<AttendeeTicketModel>, String>((ref, eventId) {
  return ref.watch(attendeeServiceProvider).getTickets(eventId);
});