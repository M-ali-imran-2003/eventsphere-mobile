import 'package:go_router/go_router.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/events/event_list_screen.dart';
import '../screens/events/event_detail_screen.dart';
import '../screens/tickets/my_tickets_screen.dart';
import '../screens/tickets/ticket_detail_screen.dart';
import '../screens/scanner/scan_ticket_screen.dart';
import '../screens/scanner/attendance_roster_screen.dart';

/// Route names centralized here so screens navigate via
/// context.goNamed(AppRoutes.eventDetail, ...) instead of
/// hardcoded path strings scattered around the app.
class AppRoutes {
  AppRoutes._();
  static const login = 'login';
  static const register = 'register';
  static const events = 'events';
  static const eventDetail = 'eventDetail';
  static const myTickets = 'myTickets';
  static const ticketDetail = 'ticketDetail';
  static const scanTicket = 'scanTicket';
  static const attendanceRoster = 'attendanceRoster';
}

final appRouter = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(path: '/login', name: AppRoutes.login, builder: (c, s) => const LoginScreen()),
    GoRoute(path: '/register', name: AppRoutes.register, builder: (c, s) => const RegisterScreen()),
    GoRoute(
      path: '/events',
      name: AppRoutes.events,
      builder: (c, s) => const EventListScreen(),
      routes: [
        GoRoute(
          path: ':eventId',
          name: AppRoutes.eventDetail,
          builder: (c, s) => EventDetailScreen(eventId: s.pathParameters['eventId']!),
        ),
      ],
    ),
    GoRoute(
      path: '/my-tickets',
      name: AppRoutes.myTickets,
      builder: (c, s) => const MyTicketsScreen(),
      routes: [
        GoRoute(
          path: ':ticketId',
          name: AppRoutes.ticketDetail,
          builder: (c, s) => TicketDetailScreen(ticketId: s.pathParameters['ticketId']!),
        ),
      ],
    ),
    // Organizer-only
    GoRoute(
      path: '/events/:eventId/scan',
      name: AppRoutes.scanTicket,
      builder: (c, s) => ScanTicketScreen(eventId: s.pathParameters['eventId']!),
    ),
    GoRoute(
      path: '/events/:eventId/attendance',
      name: AppRoutes.attendanceRoster,
      builder: (c, s) => AttendanceRosterScreen(eventId: s.pathParameters['eventId']!),
    ),
  ],
  // TODO: add a redirect() that checks StorageService for a stored
  // token and bounces unauthenticated users back to /login.
);
