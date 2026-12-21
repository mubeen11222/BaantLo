import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data/location_coordinates.dart';
import '../services/geocoding_service.dart';
import '../theme/app_theme.dart';

class PickedMapLocation {
  final LatLng point;
  final String sectorLabel;

  const PickedMapLocation({
    required this.point,
    required this.sectorLabel,
  });
}

/// Opens a modal bottom sheet with an interactive OpenStreetMap where the user
/// can search via cross-platform Nominatim geocoding or tap to pin the exact
/// pickup location for a listing.
Future<PickedMapLocation?> showMapPinPickerSheet(
  BuildContext context, {
  required LatLng initialPoint,
  required String initialSector,
}) {
  return showModalBottomSheet<PickedMapLocation>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    constraints: const BoxConstraints(maxWidth: 460),
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _MapPinPickerSheet(
      initialPoint: initialPoint,
      initialSector: initialSector,
    ),
  );
}

class _MapPinPickerSheet extends StatefulWidget {
  final LatLng initialPoint;
  final String initialSector;

  const _MapPinPickerSheet({
    required this.initialPoint,
    required this.initialSector,
  });

  @override
  State<_MapPinPickerSheet> createState() => _MapPinPickerSheetState();
}

class _MapPinPickerSheetState extends State<_MapPinPickerSheet> {
  late final MapController _mapController;
  final TextEditingController _searchController = TextEditingController();
  final GeocodingService _geocoding = GeocodingService();

  late LatLng _selectedPoint;
  late String _resolvedLabel;
  List<GeocodingPlace> _searchResults = const [];
  bool _isSearching = false;
  bool _isResolvingAddress = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedPoint = widget.initialPoint;
    _resolvedLabel = widget.initialSector.trim().isEmpty
        ? LocationCoordinates.nearestAreaName(widget.initialPoint)
        : widget.initialSector;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _mapController.dispose();
    _geocoding.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _searchResults = const [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 420), () async {
      final results = await _geocoding.searchPlaces(query);
      if (!mounted) return;
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    });
  }

  void _selectSearchResult(GeocodingPlace place) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedPoint = place.point;
      _resolvedLabel = place.label;
      _searchResults = const [];
      _searchController.text = place.label;
    });
    _mapController.move(place.point, 14.5);
  }

  Future<void> _onTapMap(TapPosition _, LatLng point) async {
    setState(() {
      _selectedPoint = point;
      _resolvedLabel = LocationCoordinates.nearestAreaName(point);
      _searchResults = const [];
      _isResolvingAddress = true;
    });

    final label = await _geocoding.reverseGeocode(point);
    if (!mounted) return;
    setState(() {
      _resolvedLabel = label;
      _isResolvingAddress = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final sheetHeight = MediaQuery.of(context).size.height * 0.80;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          children: [
            // Header + Search Input
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pin Pickup Location',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              'Search any address or tap on the map to set the pin',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search sector, street, or landmark...',
                      filled: true,
                      fillColor: AppColors.background,
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: AppColors.primaryOpacity(0.55),
                      ),
                      suffixIcon: _isSearching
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
                          : _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: AppColors.primaryOpacity(0.55),
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchResults = const []);
                                  },
                                )
                              : null,
                    ),
                  ),
                ],
              ),
            ),

            // Interactive OpenStreetMap + Floating Search Results
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _selectedPoint,
                      initialZoom: 13.5,
                      minZoom: 10.0,
                      maxZoom: 18.0,
                      onTap: _onTapMap,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: LocationCoordinates.osmTileUrl,
                        userAgentPackageName:
                            LocationCoordinates.userAgentPackageName,
                        maxZoom: 19,
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedPoint,
                            width: 48,
                            height: 48,
                            alignment: Alignment.topCenter,
                            child: const Icon(
                              Icons.location_on_rounded,
                              size: 44,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_searchResults.isNotEmpty)
                    Positioned(
                      top: 8,
                      left: 12,
                      right: 12,
                      child: Material(
                        color: AppColors.surface,
                        elevation: 6,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          constraints: const BoxConstraints(maxHeight: 200),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: _searchResults.length,
                            separatorBuilder: (_, _) => const Divider(
                              height: 1,
                              color: AppColors.border,
                            ),
                            itemBuilder: (_, idx) {
                              final place = _searchResults[idx];
                              return ListTile(
                                dense: true,
                                leading: const Icon(
                                  Icons.place_outlined,
                                  size: 18,
                                  color: AppColors.secondary,
                                ),
                                title: Text(
                                  place.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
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
                                onTap: () => _selectSearchResult(place),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Column(
                      children: [
                        _MiniMapControlBtn(
                          icon: Icons.add_rounded,
                          onTap: () => _mapController.move(
                            _mapController.camera.center,
                            (_mapController.camera.zoom + 1).clamp(10.0, 18.0),
                          ),
                        ),
                        const SizedBox(height: 6),
                        _MiniMapControlBtn(
                          icon: Icons.remove_rounded,
                          onTap: () => _mapController.move(
                            _mapController.camera.center,
                            (_mapController.camera.zoom - 1).clamp(10.0, 18.0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Footer summary + confirm
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.place_rounded,
                        size: 18,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '$_resolvedLabel  (${_selectedPoint.latitude.toStringAsFixed(4)}, ${_selectedPoint.longitude.toStringAsFixed(4)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      if (_isResolvingAddress)
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: AppColors.secondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      PickedMapLocation(
                        point: _selectedPoint,
                        sectorLabel: _resolvedLabel,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Confirm Pickup Location',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMapControlBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MiniMapControlBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
      ),
    );
  }
}
