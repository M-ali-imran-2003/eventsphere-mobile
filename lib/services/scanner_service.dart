import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../models/scan_result_model.dart';
import 'api_client.dart';

class ScannerService {
  ScannerService({required ApiClient apiClient}) : _dio = apiClient.dio;

  final Dio _dio;

  /// Checks a ticket in. The backend verifies the owner, the event, the payment,
  /// that the ticket was not used, and that the scanner is near the venue.
  /// Failures come back as { message }, shown to the organizer as they are.
  Future<ScanResultModel> checkIn(
      String eventId, {
        required String qrCodeHash,
        required double latitude,
        required double longitude,
      }) async {
    final response = await _dio.post(
      ApiEndpoints.scanTicket(eventId),
      data: {
        'qrCodeHash': qrCodeHash,
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return ScanResultModel.fromJson(response.data as Map<String, dynamic>);
  }
}