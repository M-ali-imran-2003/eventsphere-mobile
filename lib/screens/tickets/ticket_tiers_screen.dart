import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/ticket_tier_model.dart';
import '../../providers/ticket_tier_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/api_error.dart';
import '../../utils/app_message.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_indicator.dart';
import 'tier_form_sheet.dart';

class TicketTiersScreen extends ConsumerWidget {
  const TicketTiersScreen({super.key, required this.eventId});

  final String eventId;

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(ticketTiersProvider(eventId));
    try {
      await ref.read(ticketTiersProvider(eventId).future);
    } catch (_) {
      // The error is shown by the screen itself.
    }
  }

  Future<void> _openForm(BuildContext context, {TicketTierModel? tier}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => TierFormSheet(eventId: eventId, tier: tier),
    );
    if (saved == true && context.mounted) {
      AppMessage.success(
        context,
        tier == null ? 'Ticket tier added' : 'Ticket tier updated',
      );
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, TicketTierModel tier) async {
    final confirmed = await AppMessage.confirm(
      context,
      title: 'Delete "${tier.tierName}"?',
      message: 'This ticket tier will be removed permanently.',
      confirmText: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(ticketTierServiceProvider).deleteTier(eventId, tier.id);
      ref.invalidate(ticketTiersProvider(eventId));
      if (context.mounted) AppMessage.success(context, 'Ticket tier deleted');
    } catch (e) {
      if (context.mounted) AppMessage.error(context, apiErrorMessage(e));
    }
  }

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
    final tiersAsync = ref.watch(ticketTiersProvider(eventId));

    return AppScaffold(
      appBar: AppBar(title: const Text('Ticket tiers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add tier'),
      ),
      body: tiersAsync.when(
        skipLoadingOnReload: true,
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(
          message: apiErrorMessage(e),
          onRetry: () => _refresh(ref),
        ),
        data: (tiers) {
          if (tiers.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => _refresh(ref),
              child: _scrollable(
                const EmptyView(
                  icon: Icons.confirmation_number_outlined,
                  title: 'No ticket tiers yet',
                  message:
                  'Add at least one tier (for example General or VIP). An event needs one before it can be published.',
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: tiers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final tier = tiers[index];
                return _TierCard(
                  tier: tier,
                  onEdit: () => _openForm(context, tier: tier),
                  onDelete: () => _delete(context, ref, tier),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  const _TierCard({required this.tier, required this.onEdit, required this.onDelete});

  final TicketTierModel tier;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canDelete = tier.quantitySold == 0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tier.tierName,
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                formatPrice(tier.price),
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.brand600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: tier.soldFraction,
              minHeight: 8,
              backgroundColor: AppColors.brand100,
              color: tier.isSoldOut ? AppColors.error : AppColors.brand500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${tier.quantitySold} / ${tier.totalCapacity} sold'
                      '${tier.isSoldOut ? ' • Sold out' : ' • ${tier.remaining} left'}',
                  style: textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: canDelete ? onDelete : null,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Delete'),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
              ),
            ],
          ),
        ],
      ),
    );
  }
}