import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/attendee_ticket_model.dart';
import '../../providers/attendee_provider.dart';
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

enum _AttendeeFilter { all, checkedIn, notYet }

class AttendeesScreen extends ConsumerStatefulWidget {
  const AttendeesScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<AttendeesScreen> createState() => _AttendeesScreenState();
}

class _AttendeesScreenState extends ConsumerState<AttendeesScreen> {
  String _query = '';
  _AttendeeFilter _filter = _AttendeeFilter.all;

  Future<void> _refresh() async {
    ref.invalidate(eventAttendeesProvider(widget.eventId));
    try {
      await ref.read(eventAttendeesProvider(widget.eventId).future);
    } catch (_) {
      // The error is shown by the screen itself.
    }
  }

  List<AttendeeTicketModel> _apply(List<AttendeeTicketModel> tickets) {
    final q = _query.trim().toLowerCase();
    return tickets.where((t) {
      bool matchesFilter;
      if (_filter == _AttendeeFilter.checkedIn) {
        matchesFilter = t.isCheckedIn;
      } else if (_filter == _AttendeeFilter.notYet) {
        matchesFilter = !t.isCheckedIn;
      } else {
        matchesFilter = true;
      }
      final matchesQuery = q.isEmpty ||
          t.assignedName.toLowerCase().contains(q) ||
          t.assignedEmail.toLowerCase().contains(q) ||
          t.ticketReference.toLowerCase().contains(q) ||
          t.orderReference.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  void _showTicket(AttendeeTicketModel ticket) {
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
                      ticket.assignedName,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  StatusBadge(
                    label: ticket.isCheckedIn ? 'Checked in' : 'Not yet',
                    color: ticket.isCheckedIn ? AppColors.success : Colors.grey,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DetailRow(label: 'Tier', value: ticket.tierName),
              DetailRow(label: 'Ticket', value: ticket.ticketReference),
              DetailRow(label: 'Order', value: ticket.orderReference),
              DetailRow(label: 'Email', value: ticket.assignedEmail),
              DetailRow(label: 'Phone', value: ticket.assignedPhone),
              if (ticket.isCheckedIn && ticket.checkedInTime != null)
                DetailRow(
                  label: 'Checked in',
                  value: formatEventDate(ticket.checkedInTime!),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChips() {
    Widget chip(String label, _AttendeeFilter value) {
      return ChoiceChip(
        label: Text(label),
        selected: _filter == value,
        onSelected: (_) => setState(() => _filter = value),
      );
    }

    return Wrap(
      spacing: 8,
      children: [
        chip('All', _AttendeeFilter.all),
        chip('Checked in', _AttendeeFilter.checkedIn),
        chip('Not yet', _AttendeeFilter.notYet),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ticketsAsync = ref.watch(eventAttendeesProvider(widget.eventId));

    return AppScaffold(
      appBar: AppBar(title: const Text('Attendees')),
      body: ticketsAsync.when(
        skipLoadingOnReload: true,
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(message: apiErrorMessage(e), onRetry: _refresh),
        data: (tickets) {
          if (tickets.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: const Center(
                      child: EmptyView(
                        icon: Icons.groups_outlined,
                        title: 'No attendees yet',
                        message: 'Attendees appear here after tickets are sold.',
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          final checkedIn = tickets.where((t) => t.isCheckedIn).length;
          final filtered = _apply(tickets);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Checked in', style: textTheme.bodyMedium),
                      const SizedBox(height: 2),
                      Text(
                        '$checkedIn / ${tickets.length}',
                        style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: tickets.isEmpty ? 0 : checkedIn / tickets.length,
                          minHeight: 8,
                          backgroundColor: AppColors.brand100,
                          color: AppColors.brand500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppSearchField(
                  key: const ValueKey('attendees-search'),
                  hint: 'Search name, email or ticket reference',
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
                      title: 'No matching attendees',
                      message: 'Try a different search or filter.',
                    ),
                  ),
                for (final ticket in filtered) ...[
                  _AttendeeCard(ticket: ticket, onTap: () => _showTicket(ticket)),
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

class _AttendeeCard extends StatelessWidget {
  const _AttendeeCard({required this.ticket, required this.onTap});

  final AttendeeTicketModel ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.assignedName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${ticket.tierName} • ${ticket.ticketReference}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            ticket.isCheckedIn ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            color: ticket.isCheckedIn ? AppColors.success : Colors.grey,
          ),
        ],
      ),
    );
  }
}