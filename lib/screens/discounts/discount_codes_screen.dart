import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/discount_code_model.dart';
import '../../providers/discount_code_provider.dart';
import '../../providers/event_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/api_error.dart';
import '../../utils/app_message.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_indicator.dart';
import 'discount_form_sheet.dart';

class DiscountCodesScreen extends ConsumerWidget {
  const DiscountCodesScreen({super.key, required this.eventId});

  final String eventId;

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(discountCodesProvider(eventId));
    try {
      await ref.read(discountCodesProvider(eventId).future);
    } catch (_) {
      // The error is shown by the screen itself.
    }
  }

  Future<void> _openForm(
      BuildContext context,
      WidgetRef ref, {
        DiscountCodeModel? code,
      }) async {
    final eventEnd = ref.read(eventDetailProvider(eventId)).valueOrNull?.endDateTime;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DiscountFormSheet(eventId: eventId, code: code, eventEnd: eventEnd),
    );
    if (saved == true && context.mounted) {
      AppMessage.success(
        context,
        code == null ? 'Discount code added' : 'Discount code updated',
      );
    }
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, DiscountCodeModel code) async {
    try {
      await ref.read(discountCodeServiceProvider).toggleCode(eventId, code.id);
      ref.invalidate(discountCodesProvider(eventId));
    } catch (e) {
      if (context.mounted) AppMessage.error(context, apiErrorMessage(e));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, DiscountCodeModel code) async {
    final confirmed = await AppMessage.confirm(
      context,
      title: 'Delete ${code.code}?',
      message: 'This discount code will be removed permanently.',
      confirmText: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(discountCodeServiceProvider).deleteCode(eventId, code.id);
      ref.invalidate(discountCodesProvider(eventId));
      if (context.mounted) AppMessage.success(context, 'Discount code deleted');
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
    final codesAsync = ref.watch(discountCodesProvider(eventId));

    return AppScaffold(
      appBar: AppBar(title: const Text('Discount codes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add code'),
      ),
      body: codesAsync.when(
        skipLoadingOnReload: true,
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(
          message: apiErrorMessage(e),
          onRetry: () => _refresh(ref),
        ),
        data: (codes) {
          if (codes.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => _refresh(ref),
              child: _scrollable(
                const EmptyView(
                  icon: Icons.local_offer_outlined,
                  title: 'No discount codes yet',
                  message: 'Create a code like SUMMER20 to give buyers a percentage off.',
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: codes.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final code = codes[index];
                return _CodeCard(
                  code: code,
                  onToggle: () => _toggle(context, ref, code),
                  onEdit: () => _openForm(context, ref, code: code),
                  onDelete: () => _delete(context, ref, code),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _CodeCard extends StatelessWidget {
  const _CodeCard({
    required this.code,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final DiscountCodeModel code;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    String label;
    Color color;
    if (!code.isActive) {
      label = 'Off';
      color = Colors.grey;
    } else if (code.isExpired) {
      label = 'Expired';
      color = AppColors.error;
    } else if (code.isUsedUp) {
      label = 'Used up';
      color = AppColors.warning;
    } else {
      label = 'Active';
      color = AppColors.success;
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  code.code,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            code.percentLabel,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.brand600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Used ${code.timesUsed} / ${code.maxUses} • ${code.usesLeft} left',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 2),
          Text(
            'Valid until ${formatEventDate(code.validUntil)}',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Switch(value: code.isActive, onChanged: (_) => onToggle()),
              Text(code.isActive ? 'On' : 'Off', style: textTheme.bodyMedium),
              const Spacer(),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: onDelete,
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