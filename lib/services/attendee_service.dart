import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/attendee_ticket_model.dart';
import 'api_client.dart';

class AttendeeService {
  AttendeeService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  /// All tickets of an event, sorted by attendee name.
  Future<List<AttendeeTicketModel>> getTickets(String eventId) async {
    final response = await _dio.get(ApiEndpoints.getAllTickets(eventId));
    final tickets = (response.data as List)
        .map((t) => AttendeeTicketModel.fromJson(t as Map<String, dynamic>))
        .toList();
    tickets.sort(
          (a, b) => a.assignedName.toLowerCase().compareTo(b.assignedName.toLowerCase()),
    );
    return tickets;
  }
}