import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Thin typed wrapper around values loaded from `.env`.
/// Call EnvConfig.load() once in main() before runApp().
/// Read config through here everywhere else — don't call `dotenv`
/// directly outside this file.
class EnvConfig {
  EnvConfig._();

  static Future<void> load() => dotenv.load(fileName: '.env');

  static String get apiBaseUrl =>
      dotenv.get('API_BASE_URL', fallback: 'http://localhost:8080/api');

  static Duration get connectTimeout => Duration(
        milliseconds:
            int.tryParse(dotenv.get('API_CONNECT_TIMEOUT_MS', fallback: '15000')) ?? 15000,
      );

  static Duration get receiveTimeout => Duration(
        milliseconds:
            int.tryParse(dotenv.get('API_RECEIVE_TIMEOUT_MS', fallback: '15000')) ?? 15000,
      );

  static bool get enableApiLogging =>
      dotenv.get('ENABLE_API_LOGGING', fallback: 'true').toLowerCase() == 'true';

  /// Key for the countrystatecity.in API (country / state / city lists).
  static String get cscApiKey => dotenv.get('CSC_API_KEY', fallback: '');
}
