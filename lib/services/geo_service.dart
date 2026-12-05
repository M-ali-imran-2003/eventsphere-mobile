import 'package:dio/dio.dart';
import '../config/env_config.dart';
import '../models/geo_option_model.dart';
import 'lookup_exception.dart';

/// Country / state / city lists from api.countrystatecity.in.
/// Uses its own Dio on purpose: our backend token must never go to a third party.
class GeoService {
  GeoService()
      : _dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.countrystatecity.in/v1',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'X-CSCAPI-KEY': EnvConfig.cscApiKey},
    ),
  );

  final Dio _dio;

  Future<List<GeoOption>> getCountries() => _fetch('/countries');

  Future<List<GeoOption>> getStates(String countryCode) =>
      _fetch('/countries/$countryCode/states');

  Future<List<GeoOption>> getCities(String countryCode, String stateCode) =>
      _fetch('/countries/$countryCode/states/$stateCode/cities');

  Future<List<GeoOption>> _fetch(String path) async {
    if (EnvConfig.cscApiKey.isEmpty) {
      throw LookupException('CSC_API_KEY is missing in your .env file.');
    }
    try {
      final response = await _dio.get(path);
      final items = (response.data as List)
          .map((j) => GeoOption.fromJson(j as Map<String, dynamic>))
          .where((o) => o.name.isNotEmpty)
          .toList();
      items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return items;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        throw LookupException('The location service rejected the API key (check CSC_API_KEY).');
      }
      throw LookupException('Could not load locations. Check your internet connection.');
    }
  }
}