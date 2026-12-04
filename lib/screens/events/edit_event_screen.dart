import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/event_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/event_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/api_error.dart';
import '../../utils/app_message.dart';
import '../../utils/validators.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_date_time_field.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_indicator.dart';

class EditEventScreen extends ConsumerWidget {
  const EditEventScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(eventDetailProvider(eventId));

    return AppScaffold(
      appBar: AppBar(title: const Text('Edit event')),
      body: eventAsync.when(
        skipLoadingOnReload: true,
        loading: () => const LoadingIndicator(),
        error: (e, _) => ErrorView(
          message: apiErrorMessage(e),
          onRetry: () => ref.invalidate(eventDetailProvider(eventId)),
        ),
        data: (event) => _EditEventForm(event: event),
      ),
    );
  }
}

class _EditEventForm extends ConsumerStatefulWidget {
  const _EditEventForm({required this.event});

  final EventModel event;

  @override
  ConsumerState<_EditEventForm> createState() => _EditEventFormState();
}

class _EditEventFormState extends ConsumerState<_EditEventForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _venue;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _country;
  late final TextEditingController _tags;

  late DateTime _start;
  late DateTime _end;
  String? _categoryId;
  bool _categoryInitialized = false;
  XFile? _pickedImage;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _title = TextEditingController(text: e.title);
    _description = TextEditingController(text: e.description);
    _venue = TextEditingController(text: e.venue);
    _address = TextEditingController(text: e.address);
    _city = TextEditingController(text: e.city);
    _state = TextEditingController(text: e.state);
    _country = TextEditingController(text: e.country);
    _tags = TextEditingController(text: e.tags.join(', '));
    _start = e.startDateTime;
    _end = e.endDateTime;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _venue.dispose();
    _address.dispose();
    _city.dispose();
    _state.dispose();
    _country.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked != null) setState(() => _pickedImage = picked);
    } catch (_) {
      if (mounted) AppMessage.error(context, 'Could not open the gallery.');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_end.isAfter(_start)) {
      AppMessage.error(context, 'The end must be after the start.');
      return;
    }

    final tags = _tags.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    setState(() => _saving = true);
    try {
      await ref.read(eventServiceProvider).updateEvent(
        widget.event.id,
        title: _title.text,
        categoryId: _categoryId,
        start: _start,
        end: _end,
        description: _description.text,
        venue: _venue.text,
        address: _address.text,
        city: _city.text,
        state: _state.text,
        country: _country.text,
        tags: tags,
        imagePath: _pickedImage?.path,
      );

      ref.invalidate(eventDetailProvider(widget.event.id));
      ref.invalidate(orgEventsProvider);
      if (!mounted) return;
      AppMessage.success(context, 'Event updated');
      context.pop();
    } catch (e) {
      if (!mounted) return;
      AppMessage.error(context, apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _imageSection() {
    final picked = _pickedImage;
    final url = widget.event.imageUrl;

    final placeholder = Container(
      color: AppColors.brand100,
      child: const Center(
        child: Icon(Icons.image_outlined, size: 48, color: AppColors.brand600),
      ),
    );

    Widget preview;
    if (picked != null) {
      preview = Image.file(File(picked.path), fit: BoxFit.cover);
    } else if (url != null && url.isNotEmpty) {
      preview = Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    } else {
      preview = placeholder;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(height: 170, child: preview),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _saving ? null : _pickImage,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(picked == null ? 'Change image' : 'Choose another image'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        if (picked != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'The new image is uploaded when you save.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(activeCategoriesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: AppCard(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _imageSection(),
              const SizedBox(height: 16),
              _sectionTitle('Basics'),
              TextFormField(
                controller: _title,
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
                data: (categories) {
                  // Preselect the event's current category by name (first load only).
                  if (!_categoryInitialized) {
                    for (final c in categories) {
                      if (c.name == widget.event.categoryName) _categoryId = c.id;
                    }
                    _categoryInitialized = true;
                  }
                  return DropdownButtonFormField<String>(
                    value: _categoryId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    hint: Text(widget.event.categoryName ?? 'Select a category'),
                    items: categories
                        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                        .toList(),
                    onChanged: (value) => setState(() => _categoryId = value),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _tags,
                decoration: const InputDecoration(
                  labelText: 'Tags (separate with commas)',
                  prefixIcon: Icon(Icons.sell_outlined),
                ),
              ),
              _sectionTitle('Date & time'),
              AppDateTimeField(
                label: 'Starts',
                value: _start,
                firstDate: DateTime(2020),
                onChanged: (picked) => setState(() {
                  _start = picked;
                  if (!_end.isAfter(picked)) {
                    _end = picked.add(const Duration(hours: 2));
                  }
                }),
              ),
              const SizedBox(height: 16),
              AppDateTimeField(
                label: 'Ends',
                value: _end,
                firstDate: DateTime(2020),
                onChanged: (picked) => setState(() => _end = picked),
              ),
              _sectionTitle('Location'),
              TextFormField(
                controller: _venue,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Venue',
                  prefixIcon: Icon(Icons.apartment_rounded),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Address',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _city,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'City',
                  prefixIcon: Icon(Icons.location_city_rounded),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _state,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'State / Province',
                  prefixIcon: Icon(Icons.map_outlined),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _country,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Country',
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
                    : const Text('Save changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}