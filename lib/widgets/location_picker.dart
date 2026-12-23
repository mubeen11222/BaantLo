import 'dart:async';
import 'package:flutter/material.dart';
import '../services/geocoding_service.dart';
import '../theme/app_theme.dart';

class TwinCitiesLocations {
  TwinCitiesLocations._();

  static const String allFilterLabel = 'All Islamabad & Rawalpindi';

  static const List<String> islamabad = [
    'F-6, Islamabad',
    'F-7, Islamabad',
    'F-8, Islamabad',
    'F-9, Islamabad',
    'F-10, Islamabad',
    'F-11, Islamabad',
    'E-7, Islamabad',
    'E-8, Islamabad',
    'E-9, Islamabad',
    'E-11, Islamabad',
    'G-6, Islamabad',
    'G-7, Islamabad',
    'G-8, Islamabad',
    'G-9, Islamabad',
    'G-10, Islamabad',
    'G-11, Islamabad',
    'G-13, Islamabad',
    'I-8, Islamabad',
    'I-9, Islamabad',
    'I-10, Islamabad',
    'H-8, Islamabad',
    'H-12, Islamabad',
    'D-12, Islamabad',
    'Blue Area, Islamabad',
    'DHA Islamabad',
    'Bahria Town Islamabad',
    'Bahria Enclave, Islamabad',
    'Bani Gala, Islamabad',
    'Chak Shahzad, Islamabad',
    'Gulberg Greens, Islamabad',
  ];

  static const List<String> rawalpindi = [
    'Fazal Town, Rawalpindi',
    'Airport Housing Society, Rawalpindi',
    'Saddar, Rawalpindi',
    'Satellite Town, Rawalpindi',
    'Chaklala Scheme 3, Rawalpindi',
    'Bahria Town Phase 1-8, Rawalpindi',
    'DHA Rawalpindi',
    'Commercial Market, Rawalpindi',
    'Shamsabad, Rawalpindi',
    'Chandni Chowk, Rawalpindi',
    'Peshawar Road, Rawalpindi',
    'Adiala Road, Rawalpindi',
    'Westridge, Rawalpindi',
    'Tench Bhata, Rawalpindi',
    'Askari 1-14, Rawalpindi',
    'Gulzar-e-Quaid, Rawalpindi',
  ];

  static const List<String> all = [...islamabad, ...rawalpindi];
}

Future<String?> showLocationPickerSheet(
  BuildContext context, {
  required String currentLocation,
  bool includeAllOption = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 460),
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _LocationPickerSheet(
      currentLocation: currentLocation,
      includeAllOption: includeAllOption,
    ),
  );
}

class LocationPickerField extends StatelessWidget {
  final String value;
  final VoidCallback onTap;

  const LocationPickerField({
    super.key,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 16,
              color: AppColors.secondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: AppColors.primaryOpacity(0.55),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationPickerSheet extends StatefulWidget {
  final String currentLocation;
  final bool includeAllOption;

  const _LocationPickerSheet({
    required this.currentLocation,
    required this.includeAllOption,
  });

  @override
  State<_LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<_LocationPickerSheet> {
  final _searchCtrl = TextEditingController();
  final _geocoding = GeocodingService();
  String _cityFilter = 'All';
  String _query = '';
  List<GeocodingPlace> _remoteResults = const [];
  bool _isSearchingRemote = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _geocoding.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();

    final trimmed = value.trim();
    if (trimmed.length < 3) {
      setState(() {
        _remoteResults = const [];
        _isSearchingRemote = false;
      });
      return;
    }

    setState(() => _isSearchingRemote = true);
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final places = await _geocoding.searchPlaces(trimmed, limit: 5);
      if (!mounted) return;
      final localLower =
          _filteredLocations.map((e) => e.toLowerCase()).toSet();
      setState(() {
        _remoteResults = places
            .where((p) => !localLower.contains(p.label.toLowerCase()))
            .toList();
        _isSearchingRemote = false;
      });
    });
  }

  List<String> get _filteredLocations {
    List<String> base;
    if (_cityFilter == 'Islamabad') {
      base = TwinCitiesLocations.islamabad;
    } else if (_cityFilter == 'Rawalpindi') {
      base = TwinCitiesLocations.rawalpindi;
    } else {
      base = TwinCitiesLocations.all;
    }

    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? base
        : base.where((loc) => loc.toLowerCase().contains(q)).toList();

    if (widget.includeAllOption &&
        _cityFilter == 'All' &&
        (q.isEmpty ||
            TwinCitiesLocations.allFilterLabel.toLowerCase().contains(q))) {
      return [TwinCitiesLocations.allFilterLabel, ...filtered];
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredLocations;
    final maxHeight = MediaQuery.of(context).size.height * 0.72;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: maxHeight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const Text(
                'Select Area (Islamabad / Rawalpindi)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchCtrl,
                onChanged: _onQueryChanged,
                style: const TextStyle(fontSize: 12, color: AppColors.primary),
                decoration: InputDecoration(
                  hintText: 'Search F-10, Saddar, Bahria, DHA...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.primaryOpacity(0.5),
                  ),
                  suffixIcon: _isSearchingRemote
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.secondary,
                            ),
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.background,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: ['All', 'Islamabad', 'Rawalpindi'].map((city) {
                  final selected = _cityFilter == city;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        city,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AppColors.primary,
                        ),
                      ),
                      selected: selected,
                      selectedColor: AppColors.secondary,
                      backgroundColor: AppColors.background,
                      onSelected: (_) => setState(() => _cityFilter = city),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: items.isEmpty && _remoteResults.isEmpty
                    ? Center(
                        child: Text(
                          _isSearchingRemote
                              ? 'Searching OpenStreetMap...'
                              : 'No matching areas found.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primaryOpacity(0.6),
                          ),
                        ),
                      )
                    : ListView(
                        children: [
                          ...items.map((loc) {
                            final isSelected = loc == widget.currentLocation;
                            return Column(
                              children: [
                                ListTile(
                                  dense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  leading: Icon(
                                    loc == TwinCitiesLocations.allFilterLabel
                                        ? Icons.public_rounded
                                        : Icons.location_on_outlined,
                                    size: 18,
                                    color: isSelected
                                        ? AppColors.secondary
                                        : AppColors.primaryOpacity(0.55),
                                  ),
                                  title: Text(
                                    loc,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  trailing: isSelected
                                      ? const Icon(
                                          Icons.check_circle_rounded,
                                          size: 18,
                                          color: AppColors.secondary,
                                        )
                                      : null,
                                  onTap: () => Navigator.pop(context, loc),
                                ),
                                const Divider(
                                  height: 1,
                                  color: AppColors.border,
                                ),
                              ],
                            );
                          }),
                          if (_remoteResults.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
                              child: Text(
                                'MAP SEARCH RESULTS',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: AppColors.primaryOpacity(0.5),
                                ),
                              ),
                            ),
                            ..._remoteResults.map(
                              (place) => Column(
                                children: [
                                  ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    leading: const Icon(
                                      Icons.travel_explore_rounded,
                                      size: 18,
                                      color: AppColors.secondary,
                                    ),
                                    title: Text(
                                      place.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      place.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.primaryOpacity(0.55),
                                      ),
                                    ),
                                    onTap: () =>
                                        Navigator.pop(context, place.label),
                                  ),
                                  const Divider(
                                    height: 1,
                                    color: AppColors.border,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
