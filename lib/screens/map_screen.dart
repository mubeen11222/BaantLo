import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data/app_state.dart';
import '../data/location_coordinates.dart';
import '../models/rental_models.dart';
import '../theme/app_theme.dart';
import '../widgets/listing_icons.dart';
import '../widgets/listing_image.dart';
import '../widgets/map_item_pin.dart';
import '../widgets/whatsapp_sheet.dart';

class MapScreen extends StatefulWidget {
  final BaantLoState appState;
  final ValueChanged<WhatsAppSheetData> onOpenWhatsApp;
  final ValueChanged<String>? onShowToast;

  const MapScreen({
    super.key,
    required this.appState,
    required this.onOpenWhatsApp,
    this.onShowToast,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  late final AnimationController _cameraAnimController;
  Animation<double>? _cameraAnimation;
  VoidCallback? _cameraListener;

  String _selectedCategoryFilter = 'all';
  String? _selectedPinId;

  @override
  void initState() {
    super.initState();
    _selectedPinId = widget.appState.selectedMapItemOrNull?.id;
    _cameraAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void dispose() {
    _detachCameraListener();
    _cameraAnimController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _detachCameraListener() {
    final listener = _cameraListener;
    final anim = _cameraAnimation;
    if (listener != null && anim != null) {
      anim.removeListener(listener);
    }
    _cameraListener = null;
    _cameraAnimation = null;
  }

  List<RentalItem> get _filteredItems {
    final all = widget.appState.itemsInLocation.toList();
    if (_selectedCategoryFilter == 'all') return all;
    return all.where((i) => i.category == _selectedCategoryFilter).toList();
  }

  LatLng _itemPoint(RentalItem item) => widget.appState.itemPoint(item);
  LatLng get _referenceCenter => widget.appState.referenceCenter;

  Future<void> _locateMe() async {
    final result = await widget.appState.detectCurrentLocation();
    if (!mounted) return;
    if (result.point != null) {
      _animateCameraTo(result.point!, 14.5);
      widget.onShowToast?.call(
        'Located near ${widget.appState.activeLocationLabel}',
      );
    } else if (result.error != null) {
      widget.onShowToast?.call(result.error!);
    }
  }

  void _animateCameraTo(LatLng destCenter, double destZoom) {
    final startCenter = _mapController.camera.center;
    final startZoom = _mapController.camera.zoom;

    final latTween = Tween<double>(
      begin: startCenter.latitude,
      end: destCenter.latitude,
    );
    final lngTween = Tween<double>(
      begin: startCenter.longitude,
      end: destCenter.longitude,
    );
    final zoomTween = Tween<double>(begin: startZoom, end: destZoom);

    _detachCameraListener();
    _cameraAnimController.stop();
    _cameraAnimController.reset();

    final curve = CurvedAnimation(
      parent: _cameraAnimController,
      curve: Curves.easeOutCubic,
    );
    _cameraAnimation = curve;

    void listener() {
      if (!mounted) return;
      final t = curve.value;
      _mapController.move(
        LatLng(latTween.transform(t), lngTween.transform(t)),
        zoomTween.transform(t),
      );
    }

    _cameraListener = listener;
    curve.addListener(listener);
    _cameraAnimController.forward().whenComplete(() {
      if (_cameraListener == listener) {
        _detachCameraListener();
      }
    });
  }

  void _selectItemPin(RentalItem item) {
    setState(() => _selectedPinId = item.id);
    widget.appState.selectMapPin(item.id);

    final pt = _itemPoint(item);
    final currentZoom = _mapController.camera.zoom;
    final targetZoom = currentZoom < 12.8 ? 13.2 : currentZoom;

    // Shift center slightly south so the selected pin sits clearly above the
    // compact bottom preview card.
    final southShift = 0.008 / math.pow(2, targetZoom - 12.5);
    final targetCenter = LatLng(pt.latitude - southShift, pt.longitude);
    _animateCameraTo(targetCenter, targetZoom);
  }

  void _dismissPreview() {
    if (_selectedPinId != null) {
      widget.appState.selectMapPin('');
      setState(() => _selectedPinId = null);
    }
  }

  void _fitAllOrRecenter(List<RentalItem> items) {
    if (items.isEmpty) {
      _animateCameraTo(_referenceCenter, 12.5);
      return;
    }
    if (items.length == 1) {
      _animateCameraTo(_itemPoint(items.first), 14.0);
      return;
    }
    final bounds = LatLngBounds.fromPoints(items.map(_itemPoint).toList());
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(56, 130, 56, 200),
        maxZoom: 15.0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allItems = widget.appState.itemsInLocation.toList();
    final items = _filteredItems;

    RentalItem? selectedItem;
    if (_selectedPinId != null && items.isNotEmpty) {
      for (final item in items) {
        if (item.id == _selectedPinId) {
          selectedItem = item;
          break;
        }
      }
    }

    final userLocation = widget.appState.userLocationPoint;
    final userCenter = _referenceCenter;
    final initialCenter = selectedItem != null
        ? _itemPoint(selectedItem)
        : userLocation ?? (items.isNotEmpty ? _itemPoint(items.first) : userCenter);

    // Order markers so the selected pin renders cleanly on top
    final orderedItems = selectedItem == null
        ? items
        : [
            ...items.where((i) => i.id != selectedItem!.id),
            selectedItem,
          ];

    return Container(
      color: AppColors.background,
      child: Stack(
        children: [
          // Real Interactive OpenStreetMap (works identically on Android & Chrome)
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: selectedItem == null ? 12.5 : 13.2,
                minZoom: 9.5,
                maxZoom: 18.0,
                onTap: (_, _) => _dismissPreview(),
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
                    // Show user location dot ONLY when we have an actual location
                    // (live GPS, selected area filter, or signed-in profile sector)
                    if (userLocation != null)
                      Marker(
                        point: userLocation,
                        width: 40,
                        height: 40,
                        child: Tooltip(
                          message: widget.appState.isUsingLiveGps
                              ? 'Your live GPS location'
                              : 'Your area: ${widget.appState.activeLocationLabel}',
                          child: Container(
                            decoration: BoxDecoration(
                              color: widget.appState.isUsingLiveGps
                                  ? AppColors.secondaryOpacity(0.24)
                                  : AppColors.primaryOpacity(0.18),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                color: widget.appState.isUsingLiveGps
                                    ? AppColors.secondary
                                    : AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    // Interactive circular category/item icon pins
                    ...orderedItems.map((item) {
                      final isSelected = item.id == selectedItem?.id;
                      return Marker(
                        point: _itemPoint(item),
                        width: 58,
                        height: 58,
                        child: MapItemPin(
                          category: item.category,
                          title: item.title,
                          isSelected: isSelected,
                          semanticLabel: '${item.title} map pin',
                          onTap: () => _selectItemPin(item),
                        ),
                      );
                    }),
                  ],
                ),
                // OSM Attribution (required by OpenStreetMap usage policy)
                Align(
                  alignment: Alignment.bottomLeft,
                  child: AnimatedPadding(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.only(
                      left: 12,
                      bottom: selectedItem != null ? 186 : 18,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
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
                              'Nearby rentals',
                              style: TextStyle(
                                fontFamily: 'Fraunces',
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              '${items.length} of ${allItems.length} listings in this area',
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
                      InkWell(
                        onTap: _locateMe,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: widget.appState.isUsingLiveGps
                                ? AppColors.secondaryOpacity(0.18)
                                : userLocation != null
                                    ? AppColors.mist
                                    : AppColors.accentOpacity(0.30),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.appState.isLocatingUser)
                                const SizedBox(
                                  width: 10,
                                  height: 10,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.6,
                                    color: AppColors.secondary,
                                  ),
                                )
                              else
                                Icon(
                                  widget.appState.isUsingLiveGps
                                      ? Icons.gps_fixed_rounded
                                      : userLocation != null
                                          ? Icons.location_on_rounded
                                          : Icons.my_location_rounded,
                                  size: 12,
                                  color: widget.appState.isUsingLiveGps
                                      ? AppColors.secondary
                                      : AppColors.primary,
                                ),
                              const SizedBox(width: 4),
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 105),
                                child: Text(
                                  widget.appState.isUsingLiveGps
                                      ? 'Live GPS'
                                      : userLocation != null
                                          ? widget.appState.activeLocationLabel
                                              .split(',')
                                              .first
                                          : 'Use GPS',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: widget.appState.isUsingLiveGps
                                        ? AppColors.secondary
                                        : AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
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
                        onTap: () => setState(() {
                          _selectedCategoryFilter = 'all';
                        }),
                      ),
                      ...BaantLoState.categories.map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: _MapFilterChip(
                            icon: categoryIconFor(cat.id),
                            label: cat.name.split(' ').first,
                            selected: _selectedCategoryFilter == cat.id,
                            onTap: () => setState(() {
                              _selectedCategoryFilter = cat.id;
                              if (_selectedPinId != null &&
                                  !widget.appState.items.any(
                                    (i) =>
                                        i.id == _selectedPinId &&
                                        i.category == cat.id,
                                  )) {
                                _selectedPinId = null;
                                widget.appState.selectMapPin('');
                              }
                            }),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // GPS, Fit All & Zoom Controls
          AnimatedPositioned(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            right: 12,
            bottom: selectedItem != null ? 194 : 30,
            child: Column(
              children: [
                _MapControlButton(
                  tooltip: 'Use my live GPS location',
                  icon: widget.appState.isUsingLiveGps
                      ? Icons.gps_fixed_rounded
                      : Icons.my_location_rounded,
                  iconColor: widget.appState.isUsingLiveGps
                      ? AppColors.secondary
                      : AppColors.primary,
                  onTap: _locateMe,
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  tooltip: 'Fit all pins',
                  icon: Icons.fit_screen_rounded,
                  onTap: () => _fitAllOrRecenter(items),
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  tooltip: 'Zoom in',
                  icon: Icons.add_rounded,
                  onTap: () => _animateCameraTo(
                    _mapController.camera.center,
                    (_mapController.camera.zoom + 1).clamp(9.5, 18.0),
                  ),
                ),
                const SizedBox(height: 6),
                _MapControlButton(
                  tooltip: 'Zoom out',
                  icon: Icons.remove_rounded,
                  onTap: () => _animateCameraTo(
                    _mapController.camera.center,
                    (_mapController.camera.zoom - 1).clamp(9.5, 18.0),
                  ),
                ),
              ],
            ),
          ),

          // Compact Bottom Preview Card (or empty category notice)
          Positioned(
            left: 12,
            right: 12,
            bottom: 20,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.18),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: items.isEmpty
                  ? Container(
                      key: const ValueKey('map-empty-banner'),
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
                  : selectedItem == null
                      ? const SizedBox.shrink(key: ValueKey('map-no-selection'))
                      : _MapItemPreviewCard(
                          key: ValueKey(selectedItem.id),
                          item: selectedItem,
                          category: widget.appState
                              .getCategoryMeta(selectedItem.category),
                          distanceKm: widget.appState.distanceKm(selectedItem),
                          onDismiss: _dismissPreview,
                          onOpenWhatsApp: widget.appState.isAuthenticated && !hasWhatsAppNumber(selectedItem.whatsapp)
                              ? null : () => widget.onOpenWhatsApp(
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
          ),
        ],
      ),
    );
  }
}

class _MapFilterChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MapFilterChip({
    this.icon,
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 13,
                  color: selected ? AppColors.accent : AppColors.primary,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _MapControlButton({
    required this.tooltip,
    required this.icon,
    this.iconColor = AppColors.primary,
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
            child: Icon(icon, size: 18, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _MapItemPreviewCard extends StatelessWidget {
  final RentalItem item;
  final RentalCategory category;
  final double distanceKm;
  final VoidCallback onDismiss;
  final VoidCallback? onOpenWhatsApp;
  final VoidCallback onViewDetails;

  const _MapItemPreviewCard({
    super.key,
    required this.item,
    required this.category,
    required this.distanceKm,
    required this.onDismiss,
    required this.onOpenWhatsApp,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Item Photo
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ListingImage(
                      source: item.primaryImageUrl,
                      fallbackIcon: listingIconFor(item.title, item.category),
                      fallbackEmoji: item.emoji,
                      iconSize: 28,
                      width: 62,
                      height: 62,
                    ),
                    if (item.usesReferencePhoto)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 1.5),
                          color: AppColors.primaryOpacity(0.75),
                          alignment: Alignment.center,
                          child: const Text(
                            'Sample',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: AppColors.cream,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Category, Title, Location & Daily Rent Price
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.secondaryOpacity(0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  listingIconFor(item.title, item.category),
                                  size: 11,
                                  color: AppColors.secondary,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    category.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                ),
                              ],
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
                    const SizedBox(height: 4),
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
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(fontFamily: 'DM Sans'),
                            children: [
                              TextSpan(
                                text: formatPKR(item.price),
                                style: const TextStyle(
                                  fontSize: 13,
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
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '• ${item.sector}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.primaryOpacity(0.55),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: onDismiss,
                borderRadius: BorderRadius.circular(99),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.primaryOpacity(0.5),
                  ),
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
