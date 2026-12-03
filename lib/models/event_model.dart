/// Matches the backend EventDTO (GET /event/get-org-events/{orgId}).
/// status is one of: DRAFT, PUBLISHED, ACTIVE, INACTIVE, CANCELLED.
class EventModel {
  EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.venue,
    required this.address,
    required this.city,
    required this.state,
    required this.country,
    required this.startDateTime,
    required this.endDateTime,
    required this.status,
    this.imageUrl,
    this.categoryName,
    this.organizationName,
    this.lat,
    this.lon,
    this.tags = const [],
  });

  final String id;
  final String title;
  final String description;
  final String venue;
  final String address;
  final String city;
  final String state;
  final String country;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final String status;
  final String? imageUrl;
  final String? categoryName;
  final String? organizationName;
  final double? lat;
  final double? lon;
  final List<String> tags;

  bool get isDraft => status == 'DRAFT';
  bool get isPublished => status == 'PUBLISHED' || status == 'ACTIVE';
  bool get isUpcoming => status != 'CANCELLED' && endDateTime.isAfter(DateTime.now());

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      venue: json['venue'] as String? ?? '',
      address: json['address'] as String? ?? '',
      city: json['city'] as String? ?? '',
      state: json['state'] as String? ?? '',
      country: json['country'] as String? ?? '',
      startDateTime: _parseDate(json['startDateTime']),
      endDateTime: _parseDate(json['endDateTime']),
      status: json['status'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      categoryName: json['categoryName'] as String?,
      organizationName: json['organizationName'] as String?,
      lat: (json['lat'] as num?)?.toDouble(),
      lon: (json['lon'] as num?)?.toDouble(),
      tags: (json['tags'] as List?)?.map((t) => t.toString()).toList() ?? const [],
    );
  }
}

/// Backend LocalDateTime arrives as an ISO string (or, rarely, a number list).
DateTime _parseDate(dynamic value) {
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  if (value is List && value.length >= 3) {
    return DateTime(
      value[0] as int,
      value[1] as int,
      value[2] as int,
      value.length > 3 ? value[3] as int : 0,
      value.length > 4 ? value[4] as int : 0,
    );
  }
  return DateTime.now();
}