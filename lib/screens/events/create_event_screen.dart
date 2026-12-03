import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/category_provider.dart';
import '../../providers/event_provider.dart';
import '../../providers/organization_provider.dart';
import '../../utils/api_error.dart';
import '../../utils/app_message.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_scaffold.dart';

class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({super.key});

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  String? _categoryId;
  DateTime? _start;
  DateTime? _end;
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime? initial) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final date = await showDatePicker(
      context: context,
      initialDate: initial ?? today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365 * 3)),
    );
    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: initial != null
          ? TimeOfDay.fromDateTime(initial)
          : const TimeOfDay(hour: 18, minute: 0),
    );
    if (time == null) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _pickStart() async {
    final picked = await _pickDateTime(_start);
    if (picked == null) return;
    setState(() {
      _start = picked;
      // Keep the end valid: default to 2 hours after the start.
      if (_end == null || !_end!.isAfter(picked)) {
        _end = picked.add(const Duration(hours: 2));
      }
    });
  }

  Future<void> _pickEnd() async {
    final picked = await _pickDateTime(_end ?? _start);
    if (picked == null) return;
    setState(() => _end = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final start = _start;
    final end = _end;
    if (start == null || end == null) {
      AppMessage.error(context, 'Please choose the start and end date & time.');
      return;
    }
    if (!start.isAfter(DateTime.now())) {
      AppMessage.error(context, 'The start must be in the future.');
      return;
    }
    if (!end.isAfter(start)) {
      AppMessage.error(context, 'The end must be after the start.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final org = await ref.read(myOrganizationProvider.future);
      if (org == null) {
        throw Exception('No organization is linked to this account.');
      }

      await ref.read(eventServiceProvider).createDraftEvent(
        organizationId: org.id,
        title: _titleController.text.trim(),
        categoryId: _categoryId!,
        start: start,
        end: end,
      );

      ref.invalidate(orgEventsProvider);
      if (!mounted) return;
      AppMessage.success(context, 'Draft created. You can now add tickets and details.');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      AppMessage.error(context, apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categoriesAsync = ref.watch(activeCategoriesProvider);

    return AppScaffold(
      appBar: AppBar(title: const Text('New event')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: AppCard(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'This creates a draft. You can add tickets, details and an '
                      'image afterwards, then publish when it is ready.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Event title',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                  validator: (v) => Validators.required(v, fieldName: 'Event title'),
                ),
                const SizedBox(height: 16),
                categoriesAsync.when(
                  loading: () => const InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    child: Text('Loading categories...'),
                  ),
                  error: (e, _) => InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(apiErrorMessage(e))),
                        TextButton(
                          onPressed: () => ref.invalidate(activeCategoriesProvider),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                  data: (categories) => DropdownButtonFormField<String>(
                    value: _categoryId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: categories
                        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                        .toList(),
                    onChanged: (value) => setState(() => _categoryId = value),
                    validator: (v) => v == null ? 'Please select a category' : null,
                  ),
                ),
                const SizedBox(height: 16),
                _DateTimeField(label: 'Starts', value: _start, onTap: _pickStart),
                const SizedBox(height: 16),
                _DateTimeField(label: 'Ends', value: _end, onTap: _pickEnd),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                      : const Text('Create draft'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DateTimeField extends StatelessWidget {
  const _DateTimeField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today_rounded),
        ),
        child: Text(
          value == null ? 'Select date & time' : formatEventDate(value!),
          style: value == null
              ? theme.textTheme.bodyLarge?.copyWith(color: theme.hintColor)
              : theme.textTheme.bodyLarge,
        ),
      ),
    );
  }
}