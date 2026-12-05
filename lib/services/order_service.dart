import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/order_summary_model.dart';
import 'api_client.dart';

class OrderService {
  OrderService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  /// Orders of an event, newest first (the backend already sorts them).
  Future<List<OrderSummaryModel>> getOrders(String eventId) async {
    final response = await _dio.get(ApiEndpoints.orders(eventId));
    return (response.data as List)
        .map((o) => OrderSummaryModel.fromJson(o as Map<String, dynamic>))
        .toList();
  }
}