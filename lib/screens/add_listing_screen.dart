import 'dart:ui';
import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../theme/app_theme.dart';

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
  final _titleController = TextEditingController();
  final _priceController = TextEditingController(text: '1000');
  final _sectorController = TextEditingController(text: 'F-9, Islamabad');
  final _whatsappController = TextEditingController(text: '+92 301 7765432');
  final _descController = TextEditingController();
  String _selectedCategory = BaantLoState.categories.first.id;

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _sectorController.dispose();
    _whatsappController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      widget.onShowToast('Please enter an item name.');
      return;
    }
    final price = int.tryParse(_priceController.text.trim()) ?? 1000;
    widget.appState.addNewListing(
      title: title,
      category: _selectedCategory,
      price: price < 100 ? 100 : price,
      sector: _sectorController.text.trim(),
      whatsapp: _whatsappController.text.trim(),
      description: _descController.text.trim(),
    );
    _titleController.clear();
    _priceController.text = '1000';
    _descController.clear();
    widget.onShowToast('"$title" is now live on BaantLo!');
  }

  @override
  Widget build(BuildContext context) {
    final uploaded = widget.appState.addPhotoUploaded;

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'List an Item for Rent',
                style: TextStyle(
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
        // Form Body
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mock Photo Picker
                GestureDetector(
                  onTap: widget.appState.toggleAddPhoto,
                  child: CustomPaint(
                    painter: _DashedRectPainter(
                      color: uploaded ? AppColors.secondary : AppColors.border,
                      radius: 16,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: uploaded
                            ? AppColors.secondaryOpacity(0.10)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: uploaded
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    '📸',
                                    style: TextStyle(fontSize: 24),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Sample photo selected ✓',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.secondary,
                                      ),
                                    ),
                                    Text(
                                      'Tap to toggle photo',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.primaryOpacity(0.60),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                const Text('📷', style: TextStyle(fontSize: 24)),
                                const SizedBox(height: 4),
                                const Text(
                                  'Tap to pick item photos',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Simulated photo picker for prototype',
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

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel('Location / Sector'),
                          TextField(
                            controller: _sectorController,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel('WhatsApp Number'),
                          TextField(
                            controller: _whatsappController,
                            keyboardType: TextInputType.phone,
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
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Publish Rental Ad',
                      style: TextStyle(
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
