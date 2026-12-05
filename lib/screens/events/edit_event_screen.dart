import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/event_model.dart';
import '../../models/geo_option_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/event_provider.dart';
import '../../providers/location_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/api_error.dart';
import '../../utils/app_message.dart';
import '../../utils/validators.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_date_time_field.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/error_view.dart';
import '../../widgets/event_map.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/picker_field.dart';
import 'address_search_section.dart';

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
  late final TextEditingController _tags;

  late DateTime _start;
  late DateTime _end;
  String? _categoryId;
  bool _categoryInitialized = false;

  // Location. Names are what the backend stores; codes are looked up from the lists.
  String? _countryName;
  String? _stateName;
  String? _cityName;
  double? _lat;
  double? _lon;

  XFile? _pickedImage;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    String? orNull(String value) => value.trim().isEmpty ? null : value.trim();

    _title = TextEditingController(text: e.title);
    _description = TextEditingController(text: e.description);
    _venue = TextEditingController(text: e.venue);
    _address = TextEditingController(text: e.address);
    _tags = TextEditingController(text: e.tags.join(', '));
    _start = e.startDateTime;
    _end = e.endDateTime;
    _countryName = orNull(e.country);
    _stateName = orNull(e.state);
    _cityName = orNull(e.city);
    _lat = e.lat;
    _lon = e.lon;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _venue.dispose();
    _address.dispose();
    _tags.dispose();
    super.dispose();
  }

  /// Finds the code (iso2) of an option by its name.
  String? _codeFor(List<GeoOption>? options, String? name) {
    if (options == null || name == null || name.isEmpty) return null;
    final target = name.trim().toLowerCase();
    for (final option in options) {
      if (option.name.trim().toLowerCase() == target) return option.code;
    }
    return null;
  }

  String _retryText(Object error) => '${apiErrorMessage(error)} Tap to retry.';

  Future<void> _pickCountry(List<GeoOption> countries) async {
    final picked = await showOptionPicker(
      context,
      title: 'Select country',
      options: countries,
      selected: _countryName,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (picked.name != _countryName) {
        _countryName = picked.name;
        _stateName = null;
        _cityName = null;
      }
    });
  }

  Future<void> _pickState(List<GeoOption> states) async {
    final picked = await showOptionPicker(
      context,
      title: 'Select state',
      options: states,
      selected: _stateName,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (picked.name != _stateName) {
        _stateName = picked.name;
        _cityName = null;
      }
    });
  }

  Future<void> _pickCity(List<GeoOption> cities) async {
    final picked = await showOptionPicker(
      context,
      title: 'Select city',
      options: cities,
      selected: _cityName,
    );
    if (picked == null || !mounted) return;
    setState(() => _cityName = picked.name);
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
        city: _cityName,
        state: _stateName,
        country: _countryName,
        lat: _lat,
        lon: _lon,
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

  List<Widget> _locationFields(
      AsyncValue<List<GeoOption>> countriesAsync,
      String? countryCode,
      ) {
    final countries = countriesAsync.valueOrNull;

    final statesAsync =
    countryCode == null ? null : ref.watch(statesProvider(countryCode));
    final states = statesAsync?.valueOrNull;
    final stateCode = _codeFor(states, _stateName);

    final citiesAsync = (countryCode != null && stateCode != null)
        ? ref.watch(citiesProvider((countryCode, stateCode)))
        : null;
    final cities = citiesAsync?.valueOrNull;

    return [
      PickerField(
        label: 'Country',
        icon: Icons.public_rounded,
        value: _countryName,
        hint: 'Select country',
        loading: countries == null && countriesAsync.isLoading,
        errorText: (countries == null && countriesAsync.hasError)
            ? _retryText(countriesAsync.error!)
            : null,
        onTap: countries == null
            ? () => ref.invalidate(countriesProvider)
            : () => _pickCountry(countries),
      ),
      const SizedBox(height: 16),
      PickerField(
        label: 'State / Province',
        icon: Icons.map_outlined,
        value: _stateName,
        hint: countryCode == null ? 'Select a country first' : 'Select state',
        enabled: countryCode != null,
        loading: states == null && (statesAsync?.isLoading ?? false),
        errorText: (states == null && (statesAsync?.hasError ?? false))
            ? _retryText(statesAsync!.error!)
            : null,
        onTap: countryCode == null
            ? null
            : (states == null
            ? () => ref.invalidate(statesProvider(countryCode))
            : () => _pickState(states)),
      ),
      const SizedBox(height: 16),
      PickerField(
        label: 'City',
        icon: Icons.location_city_rounded,
        value: _cityName,
        hint: stateCode == null ? 'Select a state first' : 'Select city',
        enabled: stateCode != null,
        loading: cities == null && (citiesAsync?.isLoading ?? false),
        errorText: (cities == null && (citiesAsync?.hasError ?? false))
            ? _retryText(citiesAsync!.error!)
            : null,
        onTap: stateCode == null
            ? null
            : (cities == null
            ? () => ref.invalidate(citiesProvider((countryCode!, stateCode)))
            : () => _pickCity(cities)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(activeCategoriesProvider);
    final countriesAsync = ref.watch(countriesProvider);
    final countryCode = _codeFor(countriesAsync.valueOrNull, _countryName);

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
              ..._locationFields(countriesAsync, countryCode),
              const SizedBox(height: 16),
              TextFormField(
                controller: _venue,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Venue name',
                  prefixIcon: Icon(Icons.apartment_rounded),
                ),
              ),
              const SizedBox(height: 16),
              AddressSearchSection(
                countryCode: countryCode,
                onPicked: (place) => setState(() {
                  _address.text = place.displayName;
                  _lat = place.lat;
                  _lon = place.lon;
                }),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Full address',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ReadOnlyField(label: 'Latitude', value: _lat?.toStringAsFixed(6)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ReadOnlyField(label: 'Longitude', value: _lon?.toStringAsFixed(6)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_lat != null && _lon != null)
                EventMap(lat: _lat!, lon: _lon!)
              else
                Text(
                  'No map location yet. Search above and choose a result. '
                      'Ticket check-in needs it.',
                  style: Theme.of(context).textTheme.bodySmall,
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

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: Text(
        value ?? '—',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}