/// Centralized endpoint paths (relative to EnvConfig.apiBaseUrl).
/// Paths mirror what's already in the Spring Boot EventController /
/// AttendeeController — a couple are marked TODO where the exact
/// path still needs confirming against the real controller.
class ApiEndpoints {
  ApiEndpoints._();

  // --- Auth ---
  static const String login = '/auth/login';
  static const String register = '/auth/register';

  // --- Events ---
  static const String events = '/events';
  static String eventById(String eventId) => '/events/$eventId';

  // Organizer: attendance roster (already built on backend)
  static String getAllTickets(String eventId) => '/events/get-all-tickets/$eventId';

  // Organizer: QR scan / check-in (already built on backend)
  static String scanTicket(String eventId) => '/events/scan-ticket/$eventId';

  // --- Attendee ticket actions ---
  // TODO: confirm exact paths against AttendeeController.
  static const String myTickets = '/attendee/my-tickets';
  static const String transferTicket = '/attendee/transfer-ticket';
  static const String recoverTickets = '/attendee/recover-tickets';

  // --- Checkout / payments ---
  // TODO: confirm once the real PaymentProcessor endpoint is merged (Week 5).
  static const String checkout = '/checkout';
}
