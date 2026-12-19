import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data/app_state.dart';
import '../data/location_coordinates.dart';
import '../models/rental_models.dart';
import '../theme/app_theme.dart';
import '../widgets/listing_image.dart';
import '../widgets/whatsapp_sheet.dart';

class MapScreen extends StatefulWidget {
  final BaantLoState appState;
  final ValueChanged<WhatsAppSheetData> onOpenWhatsApp;

  const MapScreen({
    super.key,
    required this.appState,
    required this.onOpenWhatsApp,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  String _selectedCategoryFilter = 'all';

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  List<RentalItem> get _filteredItems {
    final all = widget.appState.items;
    if (_selectedCategoryFilter == 'all') return all;
    return all.where((i) => i.category == _selectedCategoryFilter).toList();
  }

  LatLng _itemPoint(RentalItem item) => LocationCoordinates.resolveForItem(
        latitude: item.latitude,
        longitude: item.longitude,
        sector: item.sector,
        seed: item.id,
      );

  LatLng get _referenceCenter {
    final profileSector = widget.appState.currentProfile?.sector;
    if (profileSector != null && profileSector.trim().isNotEmpty) {
      return LocationCoordinates.lookupSector(profileSector) ??
          LocationCoordinates.defaultCenter;
    }
    return LocationCoordinates.defaultCenter;
  }

  void _moveToItem(RentalItem item) {
    widget.appState.selectMapPin(item.id);
    final pt = _itemPoint(item);
    final zoom = _mapController.camera.zoom < 12.5
        ? 13.0
        : _mapController.camera.zoom;
    _mapController.move(pt, zoom);
  }

  void _fitAllOrRecenter(List<RentalItem> items) {
    if (items.isEmpty) {
      _mapController.move(_referenceCenter, 12.5);
      return;
    }
    if (items.length == 1) {
      _mapController.move(_itemPoint(items.first), 14.0);
      return;
    }
    final bounds = LatLngBounds.fromPoints(items.map(_itemPoint).toList());
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(56, 130, 56, 220),
        maxZoom: 15.0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allItems = widget.appState.items;
    final items = _filteredItems;

    RentalItem? selectedItem;
    if (items.isNotEmpty) {
      selectedItem = items.firstWhere(
        (i) => i.id == widget.appState.selectedMapPinId,
        orElse: () => items.first,
      );
    }

    final initialCenter = selectedItem != null
        ? _itemPoint(selectedItem)
        : _referenceCenter;

    final userCenter = _referenceCenter;

    // Order markers so selected pin renders cleanly on top
    final orderedItems = selectedItem == null
        ? const <RentalItem>[]
        : [
            ...items.where((i) => i.id != selectedItem!.id),
            selectedItem,
          ];

    return Container(
      color: AppColors.background,
      child: Stack(
        children: [
          // Real Interactive OpenStreetMap
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: 12.5,
                minZoom: 9.5,
                maxZoom: 18.0,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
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
                    // User reference area indicator
                    Marker(
                      point: userCenter,
                      width: 34,
                      height: 34,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.primaryOpacity(0.18),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                        ),
                      ),
                    ),
                    // Interactive rental price pins
                    ...orderedItems.map((item) {
                      final isSelected = item.id == selectedItem?.id;
                      return Marker(
                        point: _itemPoint(item),
                        width: 96,
                        height: 40,
                        child: Center(
                          child: GestureDetector(
                            onTap: () => _moveToItem(item),
                            child: AnimatedScale(
                              scale: isSelected ? 1.12 : 1.0,
                              duration: const Duration(milliseconds: 160),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.accent
                                      : AppColors.secondary,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primaryOpacity(0.30)
                                        : Colors.white.withValues(alpha: 0.85),
                                    width: isSelected ? 1.8 : 1.3,
                                  ),
                                  boxShadow: [
                                    if (isSelected)
                                      BoxShadow(
                                        color: AppColors.accentOpacity(0.45),
                                        blurRadius: 0,
                                        spreadRadius: 4,
                                      ),
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.22),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  formatPKR(item.price),
                                  maxLines: 1,
                                  overflow: TextOverflow.clip,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? AppColors.primary
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
                // OSM Attribution (required by OpenStreetMap usage policy)
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: 12,
                      bottom: selectedItem != null ? 182 : 18,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '© OpenStreetMap',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Floating Header + Category Filter Chips
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nearby Rentals Map',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              '${items.length} of ${allItems.length} items across Islamabad & RWP',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.primaryOpacity(0.60),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryOpacity(0.15),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '● Live Map',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _MapFilterChip(
                        label: 'All',
                        selected: _selectedCategoryFilter == 'all',
                        onTap: () =>
                            setState(() => _selectedCategoryFilter = 'all'),
                      ),
                      ...BaantLoState.categories.map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: _MapFilterChip(
                            label: '${cat.emoji} ${cat.name.split(' ').first}',
                            selected: _selectedCategoryFilter == cat.id,
                            onTap: () => setState(
                              () => _selectedCategoryFilter = cat.id,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Zoom & Recenter Controls
          Positioned(
            right: 12,
            bottom: selectedItem != null ? 190 : 30,
            child: Column(
              children: [
                _MapControlButton(
                  tooltip: 'Fit all pins',
                  icon: Icons.my_location_rounded,
                  onTap: () => _fitAllOrRecenter(items),
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  tooltip: 'Zoom in',
                  icon: Icons.add_rounded,
                  onTap: () => _mapController.move(
                    _mapController.camera.center,
                    (_mapController.camera.zoom + 1).clamp(9.5, 18.0),
                  ),
                ),
                const SizedBox(height: 6),
                _MapControlButton(
                  tooltip: 'Zoom out',
                  icon: Icons.remove_rounded,
                  onTap: () => _mapController.move(
                    _mapController.camera.center,
                    (_mapController.camera.zoom - 1).clamp(9.5, 18.0),
                  ),
                ),
              ],
            ),
          ),

          // Bottom Selected Pin Preview Card or Empty Banner
          Positioned(
            left: 12,
            right: 12,
            bottom: 20,
            child: selectedItem == null
                ? Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryOpacity(0.12),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      allItems.isEmpty
                          ? 'No listings available on the map yet.'
                          : 'No listings in this category yet. Tap "All" to view all items.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                : _MapItemPreviewCard(
                    item: selectedItem,
                    distanceKm: LocationCoordinates.distanceKm(
                      userCenter,
                      _itemPoint(selectedItem),
                    ),
                    onOpenWhatsApp: () => widget.onOpenWhatsApp(
                      WhatsAppSheetData(
                        owner: selectedItem!.owner,
                        number: selectedItem.whatsapp,
                        itemTitle: selectedItem.title,
                      ),
                    ),
                    onViewDetails: () => widget.appState.openItemDetail(
                      selectedItem!.id,
                      fromScreen: AppScreen.map,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MapFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MapFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(999),
      elevation: 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _MapControlButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        elevation: 3,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

class _MapItemPreviewCard extends StatelessWidget {
  final RentalItem item;
  final double distanceKm;
  final VoidCallback onOpenWhatsApp;
  final VoidCallback onViewDetails;

  const _MapItemPreviewCard({
    required this.item,
    required this.distanceKm,
    required this.onOpenWhatsApp,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOpacity(0.16),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: ListingImage(
                  source: item.imageUrls.isNotEmpty ? item.imageUrls.first : null,
                  fallbackEmoji: item.emoji,
                  emojiSize: 28,
                  width: 56,
                  height: 56,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            item.sector,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.secondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${distanceKm.toStringAsFixed(1)} km',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryOpacity(0.55),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(fontFamily: 'Inter'),
                        children: [
                          TextSpan(
                            text: formatPKR(item.price),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          TextSpan(
                            text: '/${item.priceUnit}',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.primaryOpacity(0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton(
                onPressed: onOpenWhatsApp,
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.secondaryOpacity(0.15),
                  foregroundColor: AppColors.secondary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'WhatsApp',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: onViewDetails,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'View Item Details →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
