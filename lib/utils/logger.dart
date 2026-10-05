import 'package:logger/logger.dart';

/// Shared app-wide logger. Use appLogger.i(...) / .e(...) / .d(...)
/// instead of print() (avoid_print lint rule is on).
final Logger appLogger = Logger(
  printer: PrettyPrinter(methodCount: 0, colors: true, printEmojis: true),
);
