import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../data/app_state.dart';
import '../data/location_coordinates.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/listing_image.dart';
import '../widgets/location_picker.dart';
import '../widgets/map_pin_picker.dart';

class AddListingScreen extends StatefulWidget {
  final BaantLoState appState;
  final ValueChanged<String> onShowToast;

  const AddListingScreen({
    super.key,
    required this.appState,
    required this.onShowToast,
  });

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _storageService = StorageService();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController(text: '1000');
  final _sectorController = TextEditingController(text: 'F-9, Islamabad');
  final _descController = TextEditingController();

  static const List<String> _conditions = [
    'Like New',
    'Mint Condition',
    'Excellent',
    'Good',
    'Fair',
  ];

  String? _syncedEditingId;
  String _selectedCategory = BaantLoState.categories.first.id;
  String _selectedCondition = 'Like New';
  bool _isAvailable = true;
  bool _isSubmitting = false;
  String? _submitError;
  LatLng _selectedPoint = LocationCoordinates.defaultCenter;
  List<XFile> _pickedImages = [];
  List<Uint8List> _pickedBytes = [];
  List<String> _existingImageUrls = [];

  @override
  void initState() {
    super.initState();
    _syncFromEditingItem();
  }

  @override
  void didUpdateWidget(covariant AddListingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_syncedEditingId != widget.appState.editingItem?.id) {
      _syncFromEditingItem();
    }
  }

  void _syncFromEditingItem() {
    final edit = widget.appState.editingItem;
    _syncedEditingId = edit?.id;
    _submitError = null;
    if (edit != null) {
      _titleController.text = edit.title;
      _priceController.text = '${edit.price}';
      _sectorController.text = edit.sector;
      _descController.text = edit.description;
      final validCatIds = BaantLoState.categories.map((c) => c.id).toSet();
      _selectedCategory = validCatIds.contains(edit.category)
          ? edit.category
          : BaantLoState.categories.first.id;
      _selectedCondition =
          _conditions.contains(edit.condition) ? edit.condition : 'Good';
      _isAvailable = edit.isAvailable;
      _existingImageUrls = List<String>.from(edit.imageUrls);
      _selectedPoint = LocationCoordinates.resolveForItem(
        latitude: edit.latitude,
        longitude: edit.longitude,
        sector: edit.sector,
        applySpread: false,
      );
      _pickedImages = [];
      _pickedBytes = [];
    } else {
      final defaultSector =
          widget.appState.currentProfile?.sector ?? 'F-9, Islamabad';
      _sectorController.text = defaultSector;
      _selectedPoint = LocationCoordinates.resolveForItem(
        sector: defaultSector,
        applySpread: false,
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _sectorController.dispose();
    _descController.dispose();
    super.dispose();
  }

  int get _remainingPhotoSlots =>
      (4 - _existingImageUrls.length - _pickedImages.length).clamp(0, 4);

  Future<void> _showPhotoSourcePicker() async {
    if (_remainingPhotoSlots <= 0) {
      widget.onShowToast('Maximum 4 photos allowed. Remove one to add another.');
      return;
    }

    // On Chrome/Web, open the browser file picker directly for a smooth UX.
    if (kIsWeb) {
      await _pickFromGallery();
      return;
    }

    final choice = await showModalBottomSheet<String>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 460),
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                title: const Text(
                  'Choose from Gallery',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Add up to $_remainingPhotoSlots more ${_remainingPhotoSlots == 1 ? 'photo' : 'photos'}',
                  style: const TextStyle(fontSize: 11),
                ),
                onTap: () => Navigator.pop(ctx, 'gallery'),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                title: const Text(
                  'Take a Photo',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                onTap: () => Navigator.pop(ctx, 'camera'),
              ),
            ],
          ),
        ),
      ),
    );

    if (choice == 'gallery') {
      await _pickFromGallery();
    } else if (choice == 'camera') {
      await _pickFromCamera();
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final remaining = _remainingPhotoSlots;
      if (remaining <= 0) return;
      final files = await _storageService.pickListingImages(maxImages: remaining);
      if (files.isEmpty) return;
      final bytesList = <Uint8List>[];
      for (final f in files) {
        bytesList.add(await f.readAsBytes());
      }
      if (!mounted) return;
      setState(() {
        _pickedImages.addAll(files);
        _pickedBytes.addAll(bytesList);
        _submitError = null;
      });
    } catch (e) {
      if (!mounted) return;
      widget.onShowToast('Could not pick images: ${SupabaseService.formatError(e)}');
    }
  }

  Future<void> _pickFromCamera() async {
    try {
      if (_remainingPhotoSlots <= 0) return;
      final file = await _storageService.pickSingleImage(source: ImageSource.camera);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedImages.add(file);
        _pickedBytes.add(bytes);
        _submitError = null;
      });
    } catch (e) {
      if (!mounted) return;
      widget.onShowToast('Could not open camera: ${SupabaseService.formatError(e)}');
    }
  }

  Future<void> _openMapPinPicker() async {
    final result = await showMapPinPickerSheet(
      context,
      initialPoint: _selectedPoint,
      initialSector: _sectorController.text,
    );
    if (result != null && mounted) {
      setState(() {
        _selectedPoint = result.point;
        _sectorController.text = result.sectorLabel;
      });
    }
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _submitError = 'Please enter an item name.');
      widget.onShowToast('Please enter an item name.');
      return;
    }
    final price = int.tryParse(_priceController.text.trim()) ?? 0;
    if (price < 50) {
      setState(
        () => _submitError = 'Please enter a valid daily price (min Rs 50).',
      );
      widget.onShowToast('Please enter a valid daily price (min Rs 50).');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });
    try {
      final editing = widget.appState.editingItem;
      await widget.appState.saveListing(
        existingItemId: editing?.id,
        title: title,
        category: _selectedCategory,
        price: price,
        sector: _sectorController.text.trim(),
        description: _descController.text.trim(),
        condition: _selectedCondition,
        newImages: _pickedImages,
        existingImageUrls: _existingImageUrls,
        isAvailable: _isAvailable,
        latitude: _selectedPoint.latitude,
        longitude: _selectedPoint.longitude,
      );

      if (!mounted) return;
      _titleController.clear();
      _priceController.text = '1000';
      _descController.clear();
      setState(() {
        _pickedImages = [];
        _pickedBytes = [];
        _existingImageUrls = [];
        _submitError = null;
      });
      widget.onShowToast(
        editing != null
            ? '"$title" updated successfully!'
            : '"$title" is now live on BaantLo!',
      );
    } catch (e) {
      if (!mounted) return;
      final formatted = SupabaseService.formatError(e);
      setState(() => _submitError = formatted);
      widget.onShowToast(formatted);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.appState.editingItem != null;
    final hasAnyPhotos =
        _pickedBytes.isNotEmpty || _existingImageUrls.isNotEmpty;

    return Column(
      children: [
        // Sticky Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEditing ? 'Edit Rental Listing' : 'List an Item for Rent',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jo pada hai, BaantLo — earn daily in PKR',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.primaryOpacity(0.60),
                      ),
                    ),
                  ],
                ),
              ),
              if (isEditing)
                TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => widget.appState.navigateTab(AppTab.profile),
                  child: const Text('Cancel'),
                ),
            ],
          ),
        ),
        // Form Body
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_submitError != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF5C2C2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 16,
                          color: Color(0xFFB3261E),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _submitError!,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFB3261E),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Real Image Picker (Gallery + Camera, up to 4 total)
                GestureDetector(
                  onTap: _isSubmitting ? null : _showPhotoSourcePicker,
                  child: CustomPaint(
                    painter: _DashedRectPainter(
                      color:
                          hasAnyPhotos ? AppColors.secondary : AppColors.border,
                      radius: 16,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: hasAnyPhotos
                            ? AppColors.secondaryOpacity(0.08)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: hasAnyPhotos
                          ? Column(
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    ..._existingImageUrls.asMap().entries.map(
                                          (entry) => Stack(
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: ListingImage(
                                                  source: entry.value,
                                                  fallbackEmoji: '🖼️',
                                                  emojiSize: 22,
                                                  width: 64,
                                                  height: 64,
                                                ),
                                              ),
                                              Positioned(
                                                top: 2,
                                                right: 2,
                                                child: GestureDetector(
                                                  onTap: () => setState(() =>
                                                      _existingImageUrls
                                                          .removeAt(entry.key)),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(2),
                                                    decoration:
                                                        const BoxDecoration(
                                                      color: Colors.black54,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(
                                                      Icons.close,
                                                      size: 12,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ..._pickedBytes.asMap().entries.map(
                                      (entry) => Stack(
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: Image.memory(
                                              entry.value,
                                              width: 64,
                                              height: 64,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          Positioned(
                                            top: 2,
                                            right: 2,
                                            child: GestureDetector(
                                              onTap: () => setState(() {
                                                _pickedBytes
                                                    .removeAt(entry.key);
                                                _pickedImages
                                                    .removeAt(entry.key);
                                              }),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.all(2),
                                                decoration: const BoxDecoration(
                                                  color: Colors.black54,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.close,
                                                  size: 12,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _remainingPhotoSlots > 0
                                      ? 'Tap to add more photos (${_existingImageUrls.length + _pickedBytes.length}/4 selected)'
                                      : 'Maximum 4/4 photos selected',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                const Text('📷', style: TextStyle(fontSize: 24)),
                                const SizedBox(height: 4),
                                const Text(
                                  'Tap to pick or take item photos',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Optional • up to 4 photos (Gallery or Camera)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.primaryOpacity(0.55),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                const _FieldLabel('Item Name *'),
                TextField(
                  controller: _titleController,
                  style: const TextStyle(fontSize: 12, color: AppColors.primary),
                  decoration: const InputDecoration(
                    hintText: 'e.g., Pressure Washer, GoPro Hero 11',
                  ),
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel('Category'),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            isExpanded: true,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontFamily: 'Inter',
                            ),
                            decoration: const InputDecoration(
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            items: BaantLoState.categories
                                .map(
                                  (c) => DropdownMenuItem<String>(
                                    value: c.id,
                                    child: Text(
                                      '${c.emoji} ${c.name}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedCategory = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel('Price / Day (PKR) *'),
                          TextField(
                            controller: _priceController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                const _FieldLabel('Location / Sector & Map Pin'),
                LocationPickerField(
                  value: _sectorController.text.isEmpty
                      ? 'F-9, Islamabad'
                      : _sectorController.text,
                  onTap: () async {
                    final picked = await showLocationPickerSheet(
                      context,
                      currentLocation: _sectorController.text,
                    );
                    if (picked != null && mounted) {
                      setState(() {
                        _sectorController.text = picked;
                        _selectedPoint = LocationCoordinates.resolveForItem(
                          sector: picked,
                          applySpread: false,
                        );
                      });
                    }
                  },
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _isSubmitting ? null : _openMapPinPicker,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      height: 112,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Stack(
                        children: [
                          IgnorePointer(
                            child: FlutterMap(
                              key: ValueKey(
                                '${_selectedPoint.latitude.toStringAsFixed(4)}_${_selectedPoint.longitude.toStringAsFixed(4)}',
                              ),
                              options: MapOptions(
                                initialCenter: _selectedPoint,
                                initialZoom: 13.5,
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate: LocationCoordinates.osmTileUrl,
                                  userAgentPackageName:
                                      LocationCoordinates.userAgentPackageName,
                                ),
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: _selectedPoint,
                                      width: 36,
                                      height: 36,
                                      alignment: Alignment.topCenter,
                                      child: const Icon(
                                        Icons.location_on_rounded,
                                        size: 34,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_location_alt_rounded,
                                    size: 13,
                                    color: AppColors.accent,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Adjust Pin',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                const _FieldLabel('Condition'),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCondition,
                  isExpanded: true,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontFamily: 'Inter',
                  ),
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: _conditions
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c,
                          child: Text(c),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedCondition = val);
                    }
                  },
                ),
                const SizedBox(height: 14),

                if (isEditing) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Available for Rent',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    value: _isAvailable,
                    activeTrackColor: AppColors.secondary,
                    onChanged: (v) => setState(() => _isAvailable = v),
                  ),
                  const SizedBox(height: 8),
                ],

                const _FieldLabel('Description'),
                TextField(
                  controller: _descController,
                  maxLines: 3,
                  minLines: 2,
                  style: const TextStyle(fontSize: 12, color: AppColors.primary),
                  decoration: const InputDecoration(
                    hintText: 'Included accessories, condition, pickup timings...',
                  ),
                ),
                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            isEditing ? 'Save Changes' : 'Publish Rental Ad',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedRectPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashWidth = 6.0;
    const dashSpace = 4.0;

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = distance + dashWidth;
        canvas.drawPath(
          metric.extractPath(distance, next.clamp(0, metric.length)),
          paint,
        );
        distance = next + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) =>
      oldDelegate.color != color;
}
