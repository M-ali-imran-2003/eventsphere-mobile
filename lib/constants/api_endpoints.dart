/// All paths are relative to EnvConfig.apiBaseUrl (which ends in /api).
/// Mirrors the Spring Boot controllers: Auth, Event, Organization,
/// Analytics, Category, Users.
class ApiEndpoints {
  ApiEndpoints._();

  // --- Auth ---
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';

  // --- Profile / organization ---
  static const String profile = '/users/get-profile';
  static const String myOrg = '/organization/my-org';
  static String wallet(String orgId) => '/organization/wallet/$orgId';

  // --- Events (organizer) ---
  static String orgEvents(String orgId) => '/event/get-org-events/$orgId';
  static String orgEventById(String eventId) => '/event/get-org-event-by-id/$eventId';
  static String createDraft(String orgId) => '/event/create-draft/$orgId';
  static String updateEvent(String eventId) => '/event/update-event/$eventId';
  static String publishEvent(String eventId) => '/event/publish/$eventId';
  static String unpublishEvent(String eventId) => '/event/unpublish/$eventId';
  static const String activeCategories = '/categories/get-active-categories';

  // --- Ticket tiers ---
  static String addTier(String eventId) => '/event/add-ticket-tier/$eventId';
  static String tiers(String eventId) => '/event/get-all-ticket-tiers/$eventId';
  static String updateTier(String eventId, String tierId) =>
      '/event/update-ticket-tier/$eventId/$tierId';
  static String deleteTier(String eventId, String tierId) =>
      '/event/delete-ticket-tier/$eventId/$tierId';

  // --- Sub events (agenda) ---
  static String addSubEvent(String eventId) => '/event/add-sub-event/$eventId';
  static String subEvents(String eventId) => '/event/get-sub-events/$eventId';
  static String updateSubEvent(String eventId, String subId) =>
      '/event/update-sub-event/$eventId/$subId';
  static String deleteSubEvent(String eventId, String subId) =>
      '/event/delete-sub-event/$eventId/$subId';

  // --- Sponsors ---
  static String addSponsor(String eventId) => '/event/add-sponsor/$eventId';
  static String sponsors(String eventId) => '/event/get-all-sponsors/$eventId';
  static String deleteSponsor(String eventId, String sponsorId) =>
      '/event/delete-sponsor/$eventId/$sponsorId';

  // --- Discount codes ---
  static String addDiscount(String eventId) => '/event/add-discount/$eventId';
  static String discounts(String eventId) => '/event/get-discounts/$eventId';
  static String updateDiscount(String eventId, String codeId) =>
      '/event/update-discount/$eventId/$codeId';
  static String toggleDiscount(String eventId, String codeId) =>
      '/event/toggle-discount-status/$eventId/$codeId';
  static String deleteDiscount(String eventId, String codeId) =>
      '/event/delete-discount-code/$eventId/$codeId';

  // --- Orders, tickets, check-in ---
  static String orders(String eventId) => '/event/orders/$eventId';
  static String getAllTickets(String eventId) => '/event/get-all-tickets/$eventId';
  static String scanTicket(String eventId) => '/event/scan-ticket/$eventId';

  // --- Email broadcasts ---
  static String broadcast(String eventId) => '/event/send-broadcast-email/$eventId';
  static String customEmail(String eventId) => '/event/send-custom-email/$eventId';
  static String broadcastHistory(String eventId) => '/event/get-all-broadcasts/$eventId';

  // --- Analytics ---
  static String analytics(String eventId) => '/analytics/event/$eventId';

  // --- TEMPORARY: used by the old event_service.dart, removed on Day 2 ---
  static const String events = '/event/get-all-events';
  static String eventById(String eventId) => '/event/get-org-event-by-id/$eventId';
}