import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/order_summary_model.dart';
import '../../providers/order_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/api_error.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/app_search_field.dart';
import '../../widgets/detail_row.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/status_badge.dart';

enum _OrderFilter { all, paid, refunded, other }

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String _query = '';
  _OrderFilter _filter = _OrderFilter.all;

  Future<void> _refresh() async {
    ref.invalidate(eventOrdersProvider(widget.eventId));
    try {
      await ref.read(eventOrdersProvider(widget.eventId).future);
    } catch (_) {
      // The error is shown by the screen itself.
    }
  }

  List<OrderSummaryModel> _apply(List<OrderSummaryModel> orders) {
    final q = _query.trim().toLowerCase();
    return orders.where((o) {
      bool matchesFilter;
      if (_filter == _OrderFilter.paid) {
        matchesFilter = o.isPaid;
      } else if (_filter == _OrderFilter.refunded) {
        matchesFilter = o.isRefunded;
      } else if (_filter == _OrderFilter.other) {
        matchesFilter = !o.isPaid && !o.isRefunded;
      } else {
        matchesFilter = true;
      }
      final matchesQuery = q.isEmpty ||
          o.buyerName.toLowerCase().contains(q) ||
          o.buyerEmail.toLowerCase().contains(q) ||
          o.orderReference.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  (String, Color) _statusStyle(OrderSummaryModel order) {
    if (order.isPaid) return ('Paid', AppColors.success);
    if (order.isRefunded) return ('Refunded', AppColors.warning);
    if (order.paymentStatus == 'FAILED') return ('Failed', AppColors.error);
    if (order.paymentStatus == 'CANCELLED') return ('Cancelled', Colors.grey);
    return (order.paymentStatus, Colors.grey);
  }

  void _showOrder(OrderSummaryModel order) {
    final (label, color) = _statusStyle(order);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.orderReference,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  StatusBadge(label: label, color: color),
                ],
              ),
              const SizedBox(height: 12),
              DetailRow(label: 'Buyer', value: order.buyerName),
              DetailRow(label: 'Email', value: order.buyerEmail),
              DetailRow(label: 'Phone', value: order.buyerPhone),
              DetailRow(label: 'Total', value: formatPrice(order.totalAmount)),
              DetailRow(label: 'Placed', value: formatEventDate(order.createdAt)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChips() {
    Widget chip(String label, _OrderFilter value) {
      return ChoiceChip(
        label: Text(label),
        selected: _filter == value,
        onSelected: (_) => setState(() => _filter = value),
      );
    }

    return Wrap(
      spacing: 8,
      children: [
        chip('All', _OrderFilter.all),
        chip('Paid', _OrderFilter.paid),
        chip('Refunded', _OrderFilter.refunded),
        chip('Other', _OrderFilter.other),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ordersAsync = ref.watch(eventOrdersProvider(widget.eventId));

    return AppScaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: ordersAsync.when(
        skipLoadingOnReload: true,
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(message: apiErrorMessage(e), onRetry: _refresh),
        data: (orders) {
          if (orders.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: const Center(
                      child: EmptyView(
                        icon: Icons.receipt_long_outlined,
                        title: 'No orders yet',
                        message: 'Orders appear here after buyers purchase tickets.',
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          final paidOrders = orders.where((o) => o.isPaid).toList();
          final revenue = paidOrders.fold<double>(0, (sum, o) => sum + o.totalAmount);
          final filtered = _apply(orders);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Orders', style: textTheme.bodyMedium),
                            Text(
                              '${orders.length}',
                              style: textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Revenue (paid)', style: textTheme.bodyMedium),
                            Text(
                              formatPrice(revenue),
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.brand600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppSearchField(
                  key: const ValueKey('orders-search'),
                  hint: 'Search buyer, email or reference',
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 12),
                _filterChips(),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: EmptyView(
                      icon: Icons.search_off_rounded,
                      title: 'No matching orders',
                      message: 'Try a different search or filter.',
                    ),
                  ),
                for (final order in filtered) ...[
                  _OrderCard(
                    order: order,
                    status: _statusStyle(order),
                    onTap: () => _showOrder(order),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.status, required this.onTap});

  final OrderSummaryModel order;
  final (String, Color) status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.buyerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              StatusBadge(label: status.$1, color: status.$2),
            ],
          ),
          const SizedBox(height: 4),
          Text(order.orderReference, style: textTheme.bodyMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  formatEventDate(order.createdAt),
                  style: textTheme.bodySmall,
                ),
              ),
              Text(
                formatPrice(order.totalAmount),
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.brand600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}