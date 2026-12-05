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

  /// Multipart PATCH. The backend only updates fields that are sent and not
  /// blank (so a field cannot be cleared). Only the organization OWNER can edit.
  /// The image must be JPEG or PNG.
  Future<void> updateEvent(
      String eventId, {
        String? title,
        String? categoryId,
        DateTime? start,
        DateTime? end,
        String? description,
        String? venue,
        String? address,
        String? city,
        String? state,
        String? country,
        double? lat,
        double? lon,
        List<String>? tags,
        String? imagePath,
      }) async {
    final fields = <String, dynamic>{};

    void put(String key, String? value) {
      if (value != null && value.trim().isNotEmpty) fields[key] = value.trim();
    }

    put('title', title);
    put('categoryId', categoryId);
    put('description', description);
    put('venue', venue);
    put('address', address);
    put('city', city);
    put('state', state);
    put('country', country);
    if (start != null) fields['startDatetime'] = start.toIso8601String();
    if (end != null) fields['endDatetime'] = end.toIso8601String();
    if (tags != null && tags.isNotEmpty) fields['tags'] = tags;
    if (lat != null && lon != null) {
      fields['lat'] = lat;
      fields['lon'] = lon;
    }
    if (imagePath != null) {
      final name = imagePath.split(RegExp(r'[\\/]')).last;
      final isPng = name.toLowerCase().endsWith('.png');
      fields['image'] = await MultipartFile.fromFile(
        imagePath,
        filename: name,
        contentType: DioMediaType('image', isPng ? 'png' : 'jpeg'),
      );
    }

    await _dio.patch(ApiEndpoints.updateEvent(eventId), data: FormData.fromMap(fields));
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