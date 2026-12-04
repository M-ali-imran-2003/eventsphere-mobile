import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ticket_tier_model.dart';
import '../services/ticket_tier_service.dart';
import 'core_providers.dart';

final ticketTierServiceProvider = Provider<TicketTierService>((ref) {
  return TicketTierService(apiClient: ref.watch(apiClientProvider));
});

/// Tiers of one event (by event id).
final ticketTiersProvider =
FutureProvider.autoDispose.family<List<TicketTierModel>, String>((ref, eventId) {
  return ref.watch(ticketTierServiceProvider).getTiers(eventId);
});