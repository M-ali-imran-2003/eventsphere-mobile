import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/discount_code_model.dart';
import 'api_client.dart';

class DiscountCodeService {
  DiscountCodeService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  /// Active codes first, then by expiry date.
  Future<List<DiscountCodeModel>> getCodes(String eventId) async {
    final response = await _dio.get(ApiEndpoints.discounts(eventId));
    final codes = (response.data as List)
        .map((c) => DiscountCodeModel.fromJson(c as Map<String, dynamic>))
        .toList();
    codes.sort((a, b) {
      if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
      return b.validUntil.compareTo(a.validUntil);
    });
    return codes;
  }

  /// Backend rules: code unique per event (stored uppercase), percentage 1-100,
  /// max uses >= 1, valid-until in the future and not after the event ends.
  Future<void> addCode(
      String eventId, {
        required String code,
        required double percent,
        required int maxUses,
        required DateTime validUntil,
      }) async {
    await _dio.post(
      ApiEndpoints.addDiscount(eventId),
      data: _body(code, percent, maxUses, validUntil),
    );
  }

  /// Full update (PUT). Max uses cannot go below the times already used.
  Future<void> updateCode(
      String eventId,
      String codeId, {
        required String code,
        required double percent,
        required int maxUses,
        required DateTime validUntil,
      }) async {
    await _dio.put(
      ApiEndpoints.updateDiscount(eventId, codeId),
      data: _body(code, percent, maxUses, validUntil),
    );
  }

  /// Flips ACTIVE and INACTIVE.
  Future<void> toggleCode(String eventId, String codeId) async {
    await _dio.patch(ApiEndpoints.toggleDiscount(eventId, codeId));
  }

  Future<void> deleteCode(String eventId, String codeId) async {
    await _dio.delete(ApiEndpoints.deleteDiscount(eventId, codeId));
  }

  Map<String, dynamic> _body(String code, double percent, int maxUses, DateTime validUntil) {
    return {
      'code': code,
      'discountValue': percent,
      'maxUses': maxUses,
      'validUntil': validUntil.toIso8601String(),
    };
  }
}