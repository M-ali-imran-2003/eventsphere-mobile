/// One result of an OpenStreetMap (Nominatim) address search.
class PlaceResultModel {
  PlaceResultModel({required this.displayName, required this.lat, required this.lon});

  final String displayName;
  final double lat;
  final double lon;

  factory PlaceResultModel.fromJson(Map<String, dynamic> json) {
    return PlaceResultModel(
      displayName: json['display_name'] as String? ?? '',
      lat: double.tryParse(json['lat']?.toString() ?? '') ?? 0,
      lon: double.tryParse(json['lon']?.toString() ?? '') ?? 0,
    );
  }
}