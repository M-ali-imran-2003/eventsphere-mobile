import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/common/coming_soon_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/scanner/attendance_roster_screen.dart';
import '../screens/scanner/scan_ticket_screen.dart';
import '../screens/shell/main_shell.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/events/event_list_screen.dart';
import '../screens/events/event_detail_screen.dart';
import '../screens/events/create_event_screen.dart';
import '../screens/events/edit_event_screen.dart';
import '../screens/tickets/ticket_tiers_screen.dart';
import '../screens/discounts/discount_codes_screen.dart';
import '../screens/attendees/attendees_screen.dart';
import '../screens/orders/orders_screen.dart';
/// Route names centralized here so screens navigate via
/// context.goNamed(AppRoutes.xyz) instead of hardcoded path strings.
class AppRoutes {
  AppRoutes._();
  static const splash = 'splash';
  static const login = 'login';
  static const dashboard = 'dashboard';
  static const events = 'events';
  static const wallet = 'wallet';
  static const profile = 'profile';
  static const scanTicket = 'scanTicket';
  static const attendanceRoster = 'attendanceRoster';

  // Old attendee-side names, kept so unused old screens still compile.
  static const register = 'register';
  static const eventDetail = 'eventDetail';
  static const myTickets = 'myTickets';
  static const ticketDetail = 'ticketDetail';
  static const createEvent = 'createEvent';
  static const editEvent = 'editEvent';
  static const ticketTiers = 'ticketTiers';
  static const discountCodes = 'discountCodes';
  static const eventOrders = 'eventOrders';
  static const eventAttendees = 'eventAttendees';
}

final routerProvider = Provider<GoRouter>((ref) {
  // Tells GoRouter to re-run redirect() whenever the login state changes.
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      // Still restoring the session (app start) or logging in: stay put.
      if (auth.isLoading) return null;

      final loggedIn = auth.valueOrNull != null;
      if (!loggedIn) return location == '/login' ? null : '/login';
      if (location == '/login' || location == '/splash') return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        name: AppRoutes.splash,
        builder: (c, s) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        name: AppRoutes.login,
        builder: (c, s) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/dashboard',
              name: AppRoutes.dashboard,
              builder: (c, s) => const DashboardScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/events',
              name: AppRoutes.events,
              builder: (c, s) => const EventListScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/wallet',
              name: AppRoutes.wallet,
              builder: (c, s) => const ComingSoonScreen(
                title: 'Wallet',
                icon: Icons.account_balance_wallet_rounded,
                message: 'Balance and transactions arrive in Week 3.',
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/profile',
              name: AppRoutes.profile,
              builder: (c, s) => const ProfileScreen(),
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '/events/:eventId',
        name: AppRoutes.eventDetail,
        builder: (c, s) => EventDetailScreen(eventId: s.pathParameters['eventId']!),
      ),
      GoRoute(
        path: '/create-event',
        name: AppRoutes.createEvent,
        builder: (c, s) => const CreateEventScreen(),
      ),
      // Organizer-only pages outside the tabs (old screens, replaced later).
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
      GoRoute(
        path: '/events/:eventId/edit',
        name: AppRoutes.editEvent,
        builder: (c, s) => EditEventScreen(eventId: s.pathParameters['eventId']!),
      ),
      GoRoute(
        path: '/events/:eventId/tiers',
        name: AppRoutes.ticketTiers,
        builder: (c, s) => TicketTiersScreen(eventId: s.pathParameters['eventId']!),
      ),
      GoRoute(
        path: '/events/:eventId/discounts',
        name: AppRoutes.discountCodes,
        builder: (c, s) => DiscountCodesScreen(eventId: s.pathParameters['eventId']!),
      ),
      GoRoute(
        path: '/events/:eventId/orders',
        name: AppRoutes.eventOrders,
        builder: (c, s) => OrdersScreen(eventId: s.pathParameters['eventId']!),
      ),
      GoRoute(
        path: '/events/:eventId/attendees',
        name: AppRoutes.eventAttendees,
        builder: (c, s) => AttendeesScreen(eventId: s.pathParameters['eventId']!),
      ),
    ],
  );
});