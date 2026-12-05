import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/event_model.dart';
import '../../providers/event_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/api_error.dart';
import '../../utils/app_message.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/status_chip.dart';
import 'package:go_router/go_router.dart';
import '../../routes/app_router.dart';
import '../../providers/ticket_tier_provider.dart';
import '../../providers/discount_code_provider.dart';
import '../../providers/landing_page_provider.dart';
import '../../providers/attendee_provider.dart';
import '../../providers/order_provider.dart';
import '../../utils/formatters.dart';
import '../../widgets/event_map.dart';
class EventDetailScreen extends ConsumerStatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  bool _busy = false;
  /// What the backend still requires before this event can be published.
  List<String> _missingForPublish(String eventId) {
    final tiers = ref.watch(ticketTiersProvider(eventId)).valueOrNull;
    final landing = ref.watch(landingPageProvider(eventId));

    final missing = <String>[];
    if (tiers != null && tiers.isEmpty) missing.add('at least one ticket tier');
    if (landing.hasValue && landing.value == null) {
      missing.add('a landing page (design it on the web panel)');
    }
    return missing;
  }
  Future<void> _togglePublish(EventModel event) async {
    final publishing = !event.isPublished;

    if (!publishing) {
      final confirmed = await AppMessage.confirm(
        context,
        title: 'Unpublish event?',
        message: 'The event will be hidden from buyers and moved back to draft.',
        confirmText: 'Unpublish',
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _busy = true);
    try {
      final service = ref.read(eventServiceProvider);
      if (publishing) {
        await service.publishEvent(event.id);
      } else {
        await service.unpublishEvent(event.id);
      }
      ref.invalidate(eventDetailProvider(widget.eventId));
      ref.invalidate(orgEventsProvider);
      if (!mounted) return;
      AppMessage.success(
        context,
        publishing ? 'Event published' : 'Event moved back to draft',
      );
    } catch (e) {
      if (!mounted) return;
      AppMessage.error(context, apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(eventDetailProvider(widget.eventId));

    return AppScaffold(
      appBar: AppBar(
        title: const Text('Event details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            tooltip: 'Edit event',
            onPressed: () => context.pushNamed(
              AppRoutes.editEvent,
              pathParameters: {'eventId': widget.eventId},
            ),
          ),
        ],
      ),
      body: eventAsync.when(
        skipLoadingOnReload: true,
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(
          message: apiErrorMessage(e),
          onRetry: () => ref.invalidate(eventDetailProvider(widget.eventId)),
        ),
        data: (event) => _buildBody(context, event),
      ),
    );
  }

  Widget _buildBody(BuildContext context, EventModel event) {
    final textTheme = Theme.of(context).textTheme;
    final canToggle = event.status != 'CANCELLED';
    final place = [event.city, event.state, event.country]
        .where((s) => s.isNotEmpty)
        .join(', ');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Cover(imageUrl: event.imageUrl),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                event.title,
                style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            StatusChip(status: event.status),
          ],
        ),
        if (event.categoryName != null && event.categoryName!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(event.categoryName!, style: textTheme.bodyMedium),
        ],
        const SizedBox(height: 16),
        _InfoCard(
          icon: Icons.calendar_today_rounded,
          title: 'When',
          lines: [
            'Starts: ${formatEventDate(event.startDateTime)}',
            'Ends: ${formatEventDate(event.endDateTime)}',
          ],
        ),
        const SizedBox(height: 12),
        _InfoCard(
          icon: Icons.location_on_rounded,
          title: 'Where',
          lines: [
            if (event.venue.isNotEmpty) event.venue,
            if (event.address.isNotEmpty) event.address,
            if (place.isNotEmpty) place,
          ],
        ),
        const SizedBox(height: 12),
        if (event.lat != null && event.lon != null)
          EventMap(lat: event.lat!, lon: event.lon!)
        else
          const _NoLocationNotice(),

        if (event.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          _InfoCard(
            icon: Icons.notes_rounded,
            title: 'About',
            lines: [event.description],
          ),
        ],
        if (event.tags.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: event.tags.map((t) => Chip(label: Text(t))).toList(),
          ),
        ],
        const SizedBox(height: 12),
        _TiersCard(eventId: event.id),
        const SizedBox(height: 12),
        _DiscountsCard(eventId: event.id),
        const SizedBox(height: 12),
        _LandingPageCard(eventId: event.id),
        const SizedBox(height: 12),
        _OrdersCard(eventId: event.id),
        const SizedBox(height: 12),
        _AttendeesCard(eventId: event.id),
        const SizedBox(height: 12),
        _ScanCard(eventId: event.id),
        const SizedBox(height: 24),
        if (canToggle) ...[
          if (!event.isPublished && _missingForPublish(event.id).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Before publishing you still need: '
                    '${_missingForPublish(event.id).join(' and ')}.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
            ),
          if (event.isPublished)
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _togglePublish(event),
              icon: const Icon(Icons.visibility_off_rounded),
              label: Text(_busy ? 'Please wait...' : 'Unpublish event'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: _busy ? null : () => _togglePublish(event),
              icon: const Icon(Icons.public_rounded),
              label: Text(_busy ? 'Please wait...' : 'Publish event'),
            ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: 200,
      width: double.infinity,
      color: AppColors.brand100,
      child: const Icon(Icons.event_rounded, size: 56, color: AppColors.brand600),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: (imageUrl == null || imageUrl!.isEmpty)
          ? placeholder
          : SizedBox(
        height: 200,
        width: double.infinity,
        child: Image.network(
          imageUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => placeholder,
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.lines});

  final IconData icon;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brand600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(line, style: textTheme.bodyMedium),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
class _TiersCard extends ConsumerWidget {
  const _TiersCard({required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final tiersAsync = ref.watch(ticketTiersProvider(eventId));

    final subtitle = tiersAsync.when(
      loading: () => 'Loading...',
      error: (_, __) => 'Tap to manage ticket tiers',
      data: (tiers) {
        if (tiers.isEmpty) return 'No tiers yet. Add one to be able to publish.';
        final sold = tiers.fold<int>(0, (sum, t) => sum + t.quantitySold);
        return '${tiers.length} ${tiers.length == 1 ? 'tier' : 'tiers'} • $sold sold';
      },
    );

    return AppCard(
      onTap: () => context.pushNamed(
        AppRoutes.ticketTiers,
        pathParameters: {'eventId': eventId},
      ),
      child: Row(
        children: [
          const Icon(Icons.confirmation_number_rounded, color: AppColors.brand600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ticket tiers',
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: textTheme.bodyMedium),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
class _DiscountsCard extends ConsumerWidget {
  const _DiscountsCard({required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final codesAsync = ref.watch(discountCodesProvider(eventId));

    final subtitle = codesAsync.when(
      loading: () => 'Loading...',
      error: (_, __) => 'Tap to manage discount codes',
      data: (codes) {
        if (codes.isEmpty) return 'No discount codes yet';
        final active = codes.where((c) => c.isActive && !c.isExpired && !c.isUsedUp).length;
        return '${codes.length} ${codes.length == 1 ? 'code' : 'codes'} • $active active';
      },
    );

    return AppCard(
      onTap: () => context.pushNamed(
        AppRoutes.discountCodes,
        pathParameters: {'eventId': eventId},
      ),
      child: Row(
        children: [
          const Icon(Icons.local_offer_rounded, color: AppColors.brand600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Discount codes',
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: textTheme.bodyMedium),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _LandingPageCard extends ConsumerWidget {
  const _LandingPageCard({required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final landingAsync = ref.watch(landingPageProvider(eventId));

    IconData icon;
    Color color;
    String subtitle;

    if (landingAsync.isLoading && !landingAsync.hasValue) {
      icon = Icons.hourglass_top_rounded;
      color = AppColors.brand600;
      subtitle = 'Checking...';
    } else if (landingAsync.hasError) {
      icon = Icons.cloud_off_rounded;
      color = AppColors.error;
      subtitle = 'Could not check. Tap to try again.';
    } else if (landingAsync.value == null) {
      icon = Icons.warning_amber_rounded;
      color = AppColors.warning;
      subtitle = 'Not set up yet. Design it on the web panel, then tap here to check again.';
    } else {
      final slug = landingAsync.value!.slug;
      icon = Icons.check_circle_rounded;
      color = AppColors.success;
      subtitle = (slug != null && slug.isNotEmpty) ? 'Ready • /$slug' : 'Ready';
    }

    return AppCard(
      onTap: () => ref.invalidate(landingPageProvider(eventId)),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Landing page',
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
class _OrdersCard extends ConsumerWidget {
  const _OrdersCard({required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final ordersAsync = ref.watch(eventOrdersProvider(eventId));

    final subtitle = ordersAsync.when(
      loading: () => 'Loading...',
      error: (_, __) => 'Tap to view orders',
      data: (orders) {
        if (orders.isEmpty) return 'No orders yet';
        final revenue = orders
            .where((o) => o.isPaid)
            .fold<double>(0, (sum, o) => sum + o.totalAmount);
        return '${orders.length} ${orders.length == 1 ? 'order' : 'orders'} • ${formatPrice(revenue)} paid';
      },
    );

    return AppCard(
      onTap: () => context.pushNamed(
        AppRoutes.eventOrders,
        pathParameters: {'eventId': eventId},
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_rounded, color: AppColors.brand600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Orders',
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: textTheme.bodyMedium),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _AttendeesCard extends ConsumerWidget {
  const _AttendeesCard({required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final ticketsAsync = ref.watch(eventAttendeesProvider(eventId));

    final subtitle = ticketsAsync.when(
      loading: () => 'Loading...',
      error: (_, __) => 'Tap to view attendees',
      data: (tickets) {
        if (tickets.isEmpty) return 'No attendees yet';
        final checkedIn = tickets.where((t) => t.isCheckedIn).length;
        return '${tickets.length} tickets • $checkedIn checked in';
      },
    );

    return AppCard(
      onTap: () => context.pushNamed(
        AppRoutes.eventAttendees,
        pathParameters: {'eventId': eventId},
      ),
      child: Row(
        children: [
          const Icon(Icons.groups_rounded, color: AppColors.brand600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Attendees',
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: textTheme.bodyMedium),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
class _NoLocationNotice extends StatelessWidget {
  const _NoLocationNotice();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'No map location is set for this event. Ticket check-in uses the '
                  'venue location, so edit the event and choose the address from the '
                  'search results.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanCard extends StatelessWidget {
  const _ScanCard({required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      onTap: () => context.pushNamed(
        AppRoutes.scanTicket,
        pathParameters: {'eventId': eventId},
      ),
      child: Row(
        children: [
          const Icon(Icons.qr_code_scanner_rounded, color: AppColors.brand600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Scan tickets',
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text('Check in attendees at the gate', style: textTheme.bodyMedium),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}