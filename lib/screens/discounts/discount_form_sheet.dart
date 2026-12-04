import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/discount_code_model.dart';
import '../../providers/discount_code_provider.dart';
import '../../utils/api_error.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/app_date_time_field.dart';

/// Add (code == null) or edit a discount code. Pops with `true` when saved.
class DiscountFormSheet extends ConsumerStatefulWidget {
  const DiscountFormSheet({
    super.key,
    required this.eventId,
    this.code,
    this.eventEnd,
  });

  final String eventId;
  final DiscountCodeModel? code;

  /// The event's end date. A code cannot be valid beyond it (backend rule).
  final DateTime? eventEnd;

  @override
  ConsumerState<DiscountFormSheet> createState() => _DiscountFormSheetState();
}

class _DiscountFormSheetState extends ConsumerState<DiscountFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _code;
  late final TextEditingController _percent;
  late final TextEditingController _maxUses;
  DateTime? _validUntil;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.code != null;

  @override
  void initState() {
    super.initState();
    final c = widget.code;
    _code = TextEditingController(text: c?.code ?? '');
    _percent = TextEditingController(
      text: c == null
          ? ''
          : (c.discountValue % 1 == 0
          ? c.discountValue.toStringAsFixed(0)
          : c.discountValue.toString()),
    );
    _maxUses = TextEditingController(text: c?.maxUses.toString() ?? '');

    if (c != null) {
      _validUntil = c.validUntil;
    } else if (widget.eventEnd != null && widget.eventEnd!.isAfter(DateTime.now())) {
      _validUntil = widget.eventEnd; // sensible default: until the event ends
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _percent.dispose();
    _maxUses.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final validUntil = _validUntil;
    if (validUntil == null) {
      setState(() => _error = 'Please choose the expiry date and time.');
      return;
    }
    if (!validUntil.isAfter(DateTime.now())) {
      setState(() => _error = 'The expiry must be in the future.');
      return;
    }
    final end = widget.eventEnd;
    if (end != null && validUntil.isAfter(end)) {
      setState(() => _error = 'The code cannot be valid after the event ends '
          '(${formatEventDate(end)}).');
      return;
    }

    final code = _code.text.trim().toUpperCase();
    final percent = double.parse(_percent.text.trim());
    final maxUses = int.parse(_maxUses.text.trim());

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final service = ref.read(discountCodeServiceProvider);
      if (_isEdit) {
        await service.updateCode(
          widget.eventId,
          widget.code!.id,
          code: code,
          percent: percent,
          maxUses: maxUses,
          validUntil: validUntil,
        );
      } else {
        await service.addCode(
          widget.eventId,
          code: code,
          percent: percent,
          maxUses: maxUses,
          validUntil: validUntil,
        );
      }
      ref.invalidate(discountCodesProvider(widget.eventId));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? 'Edit discount code' : 'New discount code',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_-]'))],
              decoration: const InputDecoration(
                labelText: 'Code (for example SUMMER20)',
                prefixIcon: Icon(Icons.local_offer_outlined),
              ),
              validator: (v) => Validators.required(v, fieldName: 'Code'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _percent,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: const InputDecoration(
                labelText: 'Discount percentage (1 to 100)',
                prefixIcon: Icon(Icons.percent_rounded),
              ),
              validator: (v) {
                final value = double.tryParse((v ?? '').trim());
                if (value == null) return 'Enter a percentage';
                if (value < 1 || value > 100) return 'Must be between 1 and 100';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _maxUses,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Maximum uses',
                prefixIcon: Icon(Icons.groups_outlined),
              ),
              validator: (v) {
                final value = int.tryParse((v ?? '').trim());
                if (value == null || value < 1) return 'Must be at least 1';
                final used = widget.code?.timesUsed ?? 0;
                if (value < used) return 'Cannot be lower than the $used uses so far';
                return null;
              },
            ),
            const SizedBox(height: 16),
            AppDateTimeField(
              label: 'Valid until',
              value: _validUntil,
              onChanged: (picked) => setState(() => _validUntil = picked),
            ),
            if (widget.eventEnd != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'Must be on or before the event end: ${formatEventDate(widget.eventEnd!)}',
                  style: textTheme.bodySmall,
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
                  : Text(_isEdit ? 'Save changes' : 'Add code'),
            ),
          ],
        ),
      ),
    );
  }
}