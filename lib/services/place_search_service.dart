import 'package:dio/dio.dart';
import '../constants/app_constants.dart';
import '../models/place_result_model.dart';
import 'lookup_exception.dart';

/// Address search on OpenStreetMap (Nominatim). Same query the web panel uses.
/// Usage rules of the public server: identify the app (User-Agent), at most
/// 1 request per second, and no search-as-you-type. So we only search when the
/// user presses Search.
class PlaceSearchService {
  PlaceSearchService()
      : _dio = Dio(
    BaseOptions(
      baseUrl: 'https://nominatim.openstreetmap.org',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'User-Agent': AppConstants.nominatimUserAgent,
        'Accept-Language': 'en',
      },
    ),
  );

  final Dio _dio;

  Future<List<PlaceResultModel>> search(String query, {String? countryCode}) async {
    try {
      final response = await _dio.get(
        '/search',
        queryParameters: {
          'format': 'json',
          'q': query,
          'addressdetails': 1,
          'limit': 5,
          if (countryCode != null && countryCode.isNotEmpty)
            'countrycodes': countryCode.toLowerCase(),
        },
      );
      return (response.data as List)
          .map((j) => PlaceResultModel.fromJson(j as Map<String, dynamic>))
          .where((p) => p.displayName.isNotEmpty && !(p.lat == 0 && p.lon == 0))
          .toList();
    } on DioException {
      throw LookupException('Address search failed. Check your internet connection and try again.');
    }
  }
}