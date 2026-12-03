import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/event_model.dart';
import 'api_client.dart';

class EventService {
  EventService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  /// All events of the organization, newest start date first.
  Future<List<EventModel>> getOrgEvents(String organizationId) async {
    final response = await _dio.get(ApiEndpoints.orgEvents(organizationId));
    final data = response.data as List;
    final events = data
        .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
        .toList();
    events.sort((a, b) => b.startDateTime.compareTo(a.startDateTime));
    return events;
  }

  Future<EventModel> getEventById(String eventId) async {
    final response = await _dio.get(ApiEndpoints.orgEventById(eventId));
    return EventModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Creates a DRAFT event. The backend returns plain text (no event id).
  /// Rules: start/end must be in the future, end after start, title unique
  /// in the organization, and only the organization OWNER can create.
  Future<void> createDraftEvent({
    required String organizationId,
    required String title,
    required String categoryId,
    required DateTime start,
    required DateTime end,
  }) async {
    await _dio.post(
      ApiEndpoints.createDraft(organizationId),
      data: {
        'title': title,
        'categoryId': categoryId,
        'startDatetime': start.toIso8601String(),
        'endDatetime': end.toIso8601String(),
      },
    );
  }

  /// Backend rule: needs at least one ticket tier and a landing page,
  /// otherwise it returns an error message that we show to the user.
  Future<void> publishEvent(String eventId) async {
    await _dio.post(ApiEndpoints.publishEvent(eventId));
  }

  /// Moves the event back to DRAFT.
  Future<void> unpublishEvent(String eventId) async {
    await _dio.post(ApiEndpoints.unpublishEvent(eventId));
  }
}