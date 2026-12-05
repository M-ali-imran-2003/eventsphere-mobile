import 'package:flutter/material.dart';
import '../models/geo_option_model.dart';
import '../theme/app_colors.dart';
import 'app_search_field.dart';

/// Read-only field that opens a searchable list when tapped.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.hint,
    required this.onTap,
    this.enabled = true,
    this.loading = false,
    this.errorText,
  });

  final String label;
  final IconData icon;
  final String? value;
  final String hint;
  final VoidCallback? onTap;
  final bool enabled;
  final bool loading;

  /// When set, the field shows this message (in red) and tapping retries.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasValue = value != null && value!.isNotEmpty;

    String text;
    Color? color;
    if (loading) {
      text = 'Loading...';
      color = theme.hintColor;
    } else if (errorText != null) {
      text = errorText!;
      color = theme.colorScheme.error;
    } else if (hasValue) {
      text = value!;
    } else {
      text = hint;
      color = theme.hintColor;
    }

    return InkWell(
      onTap: enabled && !loading ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          enabled: enabled,
          prefixIcon: Icon(icon),
          suffixIcon: loading
              ? const Padding(
            padding: EdgeInsets.all(14),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
              : const Icon(Icons.arrow_drop_down_rounded),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge?.copyWith(color: color),
        ),
      ),
    );
  }
}

/// Opens a searchable bottom sheet and returns the chosen option (or null).
Future<GeoOption?> showOptionPicker(
    BuildContext context, {
      required String title,
      required List<GeoOption> options,
      String? selected,
    }) {
  return showModalBottomSheet<GeoOption>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SizedBox(
      height: MediaQuery.of(context).size.height * 0.8,
      child: _OptionPickerSheet(title: title, options: options, selected: selected),
    ),
  );
}

class _OptionPickerSheet extends StatefulWidget {
  const _OptionPickerSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<GeoOption> options;
  final String? selected;

  @override
  State<_OptionPickerSheet> createState() => _OptionPickerSheetState();
}

class _OptionPickerSheetState extends State<_OptionPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.options
        : widget.options.where((o) => o.name.toLowerCase().contains(q)).toList();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          AppSearchField(
            hint: 'Search',
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No matches'))
                : ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final option = filtered[index];
                final isSelected = option.name == widget.selected;
                return ListTile(
                  title: Text(option.name),
                  trailing: isSelected
                      ? const Icon(Icons.check_rounded, color: AppColors.brand600)
                      : null,
                  onTap: () => Navigator.of(context).pop(option),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}