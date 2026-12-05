/// Friendly error for the third-party lookups (countries, address search).
class LookupException implements Exception {
  LookupException(this.message);

  final String message;

  @override
  String toString() => message;
}