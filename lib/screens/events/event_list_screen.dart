import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/event_provider.dart';
import '../../providers/organization_provider.dart';
import '../../utils/api_error.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/event_card.dart';
import '../../widgets/loading_indicator.dart';
import 'package:go_router/go_router.dart';
import '../../routes/app_router.dart';

class EventListScreen extends ConsumerWidget {
  const EventListScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(myOrganizationProvider);
    ref.invalidate(orgEventsProvider);
    try {
      await ref.read(orgEventsProvider.future);
    } catch (_) {
      // The error is shown by the screen itself.
    }
  }

  /// Lets pull-to-refresh work even when the content is short or empty.
  Widget _scrollable(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orgAsync = ref.watch(myOrganizationProvider);
    final eventsAsync = ref.watch(orgEventsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Events')),
      floatingActionButton: orgAsync.valueOrNull == null
          ? null
          : FloatingActionButton.extended(
        onPressed: () => context.pushNamed(AppRoutes.createEvent),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New event'),
      ),
      body: orgAsync.when(
        skipLoadingOnReload: true,
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(
          message: apiErrorMessage(e),
          onRetry: () => _refresh(ref),
        ),
        data: (org) {
          if (org == null) {
            return RefreshIndicator(
              onRefresh: () => _refresh(ref),
              child: _scrollable(
                const EmptyView(
                  icon: Icons.business_rounded,
                  title: 'No organization yet',
                  message:
                  'Create your organization on the web panel, then pull down to refresh.',
                ),
              ),
            );
          }

          return eventsAsync.when(
            skipLoadingOnReload: true,
            loading: () => const LoadingIndicator(),
            error: (e, _) => ErrorView(
              message: apiErrorMessage(e),
              onRetry: () => _refresh(ref),
            ),
            data: (events) {
              if (events.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () => _refresh(ref),
                  child: _scrollable(
                    const EmptyView(
                      icon: Icons.event_busy_rounded,
                      title: 'No events yet',
                      message: 'Events you create will show up here.',
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => _refresh(ref),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                  itemCount: events.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final event = events[index];
                    return EventCard(
                      event: event,
                      onTap: () => context.pushNamed(
                        AppRoutes.eventDetail,
                        pathParameters: {'eventId': event.id},
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}