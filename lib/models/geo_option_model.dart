/// One country, state or city from the countrystatecity.in API.
/// Countries and states have an `iso2` code; cities only have an id.
class GeoOption {
  GeoOption({required this.name, required this.code});

  final String name;
  final String code;

  factory GeoOption.fromJson(Map<String, dynamic> json) {
    return GeoOption(
      name: json['name'] as String? ?? '',
      code: (json['iso2'] ?? json['id'])?.toString() ?? '',
    );
  }
}