/// Field names mirror the `events` table / EventController response
/// (event_id, title, venue_name, city, start_datetime, end_datetime,
/// image_url) — adjust key casing here if the backend DTO serializes
/// them differently (camelCase vs snake_case).
class EventModel {
  EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.venueName,
    required this.city,
    required this.startDateTime,
    required this.endDateTime,
    this.imageUrl,
  });

  final String id;
  final String title;
  final String description;
  final String venueName;
  final String city;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final String? imageUrl;

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['eventId']?.toString() ?? json['event_id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      venueName: json['venueName'] as String? ?? json['venue_name'] as String? ?? '',
      city: json['city'] as String? ?? '',
      startDateTime: DateTime.tryParse(
            json['startDatetime'] as String? ?? json['start_datetime'] as String? ?? '',
          ) ??
          DateTime.now(),
      endDateTime: DateTime.tryParse(
            json['endDatetime'] as String? ?? json['end_datetime'] as String? ?? '',
          ) ??
          DateTime.now(),
      imageUrl: json['imageUrl'] as String? ?? json['image_url'] as String?,
    );
  }
}
