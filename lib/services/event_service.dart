import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/event_model.dart';
import 'api_client.dart';

class EventService {
  EventService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  Future<List<EventModel>> getEvents() async {
    final response = await _dio.get(ApiEndpoints.events);
    final data = response.data as List;
    return data.map((e) => EventModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<EventModel> getEventById(String eventId) async {
    final response = await _dio.get(ApiEndpoints.eventById(eventId));
    return EventModel.fromJson(response.data as Map<String, dynamic>);
  }
}
