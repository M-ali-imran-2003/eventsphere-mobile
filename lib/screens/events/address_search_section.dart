import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/place_result_model.dart';
import '../../providers/location_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/api_error.dart';

/// Search box + results, like the web panel. Searches only when the user
/// presses Search (or the keyboard's search key), never while typing.
class AddressSearchSection extends ConsumerStatefulWidget {
  const AddressSearchSection({super.key, required this.onPicked, this.countryCode});

  final ValueChanged<PlaceResultModel> onPicked;

  /// Country code (iso2) to prefer results from, when a country is selected.
  final String? countryCode;

  @override
  ConsumerState<AddressSearchSection> createState() => _AddressSearchSectionState();
}

class _AddressSearchSectionState extends ConsumerState<AddressSearchSection> {
  final _controller = TextEditingController();
  List<PlaceResultModel> _results = [];
  bool _loading = false;
  bool _searched = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_loading) return;

    final query = _controller.text.trim();
    if (query.length < 3) {
      setState(() {
        _error = 'Type at least 3 characters to search.';
        _results = [];
        _searched = false;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await ref
          .read(placeSearchServiceProvider)
          .search(query, countryCode: widget.countryCode);
      if (!mounted) return;
      setState(() {
        _results = results;
        _searched = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(e);
        _results = [];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Search for the venue address, then choose a result. It fills the full '
              'address and the map location.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: const InputDecoration(
                  labelText: 'Search address or place',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _loading ? null : _search,
              style: FilledButton.styleFrom(
                minimumSize: const Size(88, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _loading
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
                  : const Text('Search'),
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_searched && _results.isEmpty && _error == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'No places found. Try a different or shorter search.',
              style: textTheme.bodyMedium,
            ),
          ),
        if (_results.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.brand200),
            ),
            child: Column(
              children: [
                for (final place in _results)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined, color: AppColors.brand600),
                    title: Text(place.displayName, maxLines: 3, overflow: TextOverflow.ellipsis),
                    onTap: () {
                      widget.onPicked(place);
                      setState(() {
                        _results = [];
                        _searched = false;
                      });
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}