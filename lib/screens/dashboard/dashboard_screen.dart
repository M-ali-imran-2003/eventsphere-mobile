import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/event_model.dart';
import '../../providers/event_provider.dart';
import '../../providers/organization_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/api_error.dart';
import '../../widgets/app_card.dart';
import '../../widgets/error_view.dart';
import '../../widgets/event_card.dart';
import '../../widgets/app_avatar.dart';
import 'package:go_router/go_router.dart';
import '../../routes/app_router.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(myOrganizationProvider);
    ref.invalidate(orgEventsProvider);
    try {
      await ref.read(orgEventsProvider.future);
    } catch (_) {
      // The error is shown by the screen itself.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final orgAsync = ref.watch(myOrganizationProvider);
    final eventsAsync = ref.watch(orgEventsProvider);

    final org = orgAsync.valueOrNull;
    final events = eventsAsync.valueOrNull;
    final hasNoOrg = orgAsync.hasValue && org == null;

    String stat(int Function(List<EventModel>) count) =>
        events == null ? '—' : count(events).toString();

    final upcoming = (events ?? <EventModel>[]).where((e) => e.isUpcoming).toList()
      ..sort((a, b) => a.startDateTime.compareTo(b.startDateTime));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: Row(
                children: [
                  AppAvatar(
                    imageUrl: org?.imageUrl,
                    fallbackIcon: Icons.business_rounded,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back',
                          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          org?.name ?? 'Your organizer workspace',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (hasNoOrg) ...[
              const SizedBox(height: 12),
              AppCard(
                child: Text(
                  'No organization is linked to this account yet. Create one on '
                      'the web panel, then pull down to refresh.',
                  style: textTheme.bodyMedium,
                ),
              ),
            ],
            if (org != null && !org.isActive) ...[
              const SizedBox(height: 12),
              AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your organization is not active, so events may be unavailable.',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (eventsAsync.hasError && events == null) ...[
              const SizedBox(height: 12),
              AppCard(
                child: ErrorView(
                  message: apiErrorMessage(eventsAsync.error!),
                  onRetry: () => _refresh(ref),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    icon: Icons.event_rounded,
                    label: 'Total events',
                    value: stat((list) => list.length),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    icon: Icons.public_rounded,
                    label: 'Published',
                    value: stat((list) => list.where((e) => e.isPublished).length),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    icon: Icons.edit_note_rounded,
                    label: 'Drafts',
                    value: stat((list) => list.where((e) => e.isDraft).length),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    icon: Icons.upcoming_rounded,
                    label: 'Upcoming',
                    value: stat((list) => list.where((e) => e.isUpcoming).length),
                  ),
                ),
              ],
            ),
            if (upcoming.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Next event',
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              EventCard(
                event: upcoming.first,
                onTap: () => context.pushNamed(
                  AppRoutes.eventDetail,
                  pathParameters: {'eventId': upcoming.first.id},
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.brand600),
          const SizedBox(height: 12),
          Text(
            value,
            style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(label, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}