import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/order_summary_model.dart';
import '../services/order_service.dart';
import 'core_providers.dart';

final orderServiceProvider = Provider<OrderService>((ref) {
  return OrderService(apiClient: ref.watch(apiClientProvider));
});

/// Orders of one event (by event id).
final eventOrdersProvider =
FutureProvider.autoDispose.family<List<OrderSummaryModel>, String>((ref, eventId) {
  return ref.watch(orderServiceProvider).getOrders(eventId);
});