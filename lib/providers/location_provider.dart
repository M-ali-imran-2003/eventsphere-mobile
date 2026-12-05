import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/geo_option_model.dart';
import '../services/geo_service.dart';
import '../services/place_search_service.dart';

final geoServiceProvider = Provider<GeoService>((ref) => GeoService());

final placeSearchServiceProvider =
Provider<PlaceSearchService>((ref) => PlaceSearchService());

/// Lists are cached for the whole session (they rarely change).
final countriesProvider = FutureProvider<List<GeoOption>>((ref) {
  return ref.watch(geoServiceProvider).getCountries();
});

final statesProvider =
FutureProvider.family<List<GeoOption>, String>((ref, countryCode) {
  return ref.watch(geoServiceProvider).getStates(countryCode);
});

/// Key is (countryCode, stateCode).
final citiesProvider =
FutureProvider.family<List<GeoOption>, (String, String)>((ref, key) {
  return ref.watch(geoServiceProvider).getCities(key.$1, key.$2);
});