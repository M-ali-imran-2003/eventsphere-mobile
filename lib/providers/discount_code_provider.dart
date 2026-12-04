import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/discount_code_model.dart';
import '../services/discount_code_service.dart';
import 'core_providers.dart';

final discountCodeServiceProvider = Provider<DiscountCodeService>((ref) {
  return DiscountCodeService(apiClient: ref.watch(apiClientProvider));
});

/// Discount codes of one event (by event id).
final discountCodesProvider =
FutureProvider.autoDispose.family<List<DiscountCodeModel>, String>((ref, eventId) {
  return ref.watch(discountCodeServiceProvider).getCodes(eventId);
});