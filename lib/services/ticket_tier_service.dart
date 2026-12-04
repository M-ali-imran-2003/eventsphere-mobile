import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/ticket_tier_model.dart';
import 'api_client.dart';

class TicketTierService {
  TicketTierService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  /// Tiers of an event, cheapest first.
  Future<List<TicketTierModel>> getTiers(String eventId) async {
    final response = await _dio.get(ApiEndpoints.tiers(eventId));
    final tiers = (response.data as List)
        .map((t) => TicketTierModel.fromJson(t as Map<String, dynamic>))
        .toList();
    tiers.sort((a, b) => a.price.compareTo(b.price));
    return tiers;
  }

  /// Backend rules: name unique per event, price >= 0, capacity >= 1,
  /// only the organization OWNER can manage tiers.
  Future<void> addTier(
      String eventId, {
        required String name,
        required double price,
        required int capacity,
      }) async {
    await _dio.post(
      ApiEndpoints.addTier(eventId),
      data: {'tierName': name, 'price': price, 'totalCapacity': capacity},
    );
  }

  /// Capacity cannot be lowered below the number of tickets already sold.
  Future<void> updateTier(
      String eventId,
      String tierId, {
        required String name,
        required double price,
        required int capacity,
      }) async {
    await _dio.patch(
      ApiEndpoints.updateTier(eventId, tierId),
      data: {'tierName': name, 'price': price, 'totalCapacity': capacity},
    );
  }

  /// Not allowed once tickets have been sold.
  Future<void> deleteTier(String eventId, String tierId) async {
    await _dio.delete(ApiEndpoints.deleteTier(eventId, tierId));
  }
}