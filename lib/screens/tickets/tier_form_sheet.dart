import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/ticket_tier_model.dart';
import '../../providers/ticket_tier_provider.dart';
import '../../utils/api_error.dart';
import '../../utils/validators.dart';

/// Add (tier == null) or edit a ticket tier. Pops with `true` when saved.
class TierFormSheet extends ConsumerStatefulWidget {
  const TierFormSheet({super.key, required this.eventId, this.tier});

  final String eventId;
  final TicketTierModel? tier;

  @override
  ConsumerState<TierFormSheet> createState() => _TierFormSheetState();
}

class _TierFormSheetState extends ConsumerState<TierFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _capacity;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.tier != null;

  @override
  void initState() {
    super.initState();
    final t = widget.tier;
    _name = TextEditingController(text: t?.tierName ?? '');
    _price = TextEditingController(
      text: t == null
          ? ''
          : (t.price == t.price.roundToDouble()
          ? t.price.toStringAsFixed(0)
          : t.price.toString()),
    );
    _capacity = TextEditingController(text: t?.totalCapacity.toString() ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _name.text.trim();
    final price = double.parse(_price.text.trim());
    final capacity = int.parse(_capacity.text.trim());

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final service = ref.read(ticketTierServiceProvider);
      if (_isEdit) {
        await service.updateTier(
          widget.eventId,
          widget.tier!.id,
          name: name,
          price: price,
          capacity: capacity,
        );
      } else {
        await service.addTier(widget.eventId, name: name, price: price, capacity: capacity);
      }
      ref.invalidate(ticketTiersProvider(widget.eventId));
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
              _isEdit ? 'Edit ticket tier' : 'New ticket tier',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Tier name (for example VIP)',
                prefixIcon: Icon(Icons.confirmation_number_outlined),
              ),
              validator: (v) => Validators.required(v, fieldName: 'Tier name'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: const InputDecoration(
                labelText: 'Price (0 = free)',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              validator: (v) {
                final value = double.tryParse((v ?? '').trim());
                if (value == null) return 'Enter a price (0 for free)';
                if (value < 0) return 'Price cannot be negative';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Total capacity',
                prefixIcon: Icon(Icons.groups_outlined),
              ),
              validator: (v) {
                final value = int.tryParse((v ?? '').trim());
                if (value == null || value < 1) return 'Capacity must be at least 1';
                final sold = widget.tier?.quantitySold ?? 0;
                if (value < sold) {
                  return 'Cannot be lower than the $sold tickets already sold';
                }
                return null;
              },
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
                  : Text(_isEdit ? 'Save changes' : 'Add tier'),
            ),
          ],
        ),
      ),
    );
  }
}