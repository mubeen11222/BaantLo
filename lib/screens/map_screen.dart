import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../models/rental_models.dart';
import '../theme/app_theme.dart';
import '../widgets/whatsapp_sheet.dart';

class MapScreen extends StatelessWidget {
  final BaantLoState appState;
  final ValueChanged<WhatsAppSheetData> onOpenWhatsApp;

  const MapScreen({
    super.key,
    required this.appState,
    required this.onOpenWhatsApp,
  });

  @override
  Widget build(BuildContext context) {
    final selectedItem = appState.selectedMapItemOrNull;
    if (selectedItem == null) {
      return const Center(
        child: Text(
          'No listings available on the map yet.',
          style: TextStyle(color: AppColors.primary, fontSize: 13),
        ),
      );
    }
    // Draw unselected pins first and selected pin on top
    final orderedItems = [
      ...appState.items.where((i) => i.id != selectedItem.id),
      selectedItem,
    ];

    return Container(
      color: AppColors.background,
      child: Stack(
        children: [
          // Stylized Vector Map of Islamabad Sectors + Clickable Pins
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;

                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _IslamabadVectorMapPainter(),
                      ),
                    ),
                    ...orderedItems.map((item) {
                      final isSelected = item.id == selectedItem.id;
                      final left = (item.mapX / 100.0) * width;
                      final top = (item.mapY / 100.0) * height;
                      return Positioned(
                        left: left,
                        top: top,
                        child: FractionalTranslation(
                          translation: const Offset(-0.5, -0.5),
                          child: GestureDetector(
                            onTap: () => appState.selectMapPin(item.id),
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
                                        ? AppColors.primaryOpacity(0.25)
                                        : Colors.white.withValues(alpha: 0.65),
                                    width: isSelected ? 1.5 : 1.2,
                                  ),
                                  boxShadow: [
                                    if (isSelected)
                                      BoxShadow(
                                        color: AppColors.accentOpacity(0.45),
                                        blurRadius: 0,
                                        spreadRadius: 4,
                                      ),
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.16),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  formatPKR(item.price),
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
                );
              },
            ),
          ),

          // Floating Header
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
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
                  Column(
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
                        '${appState.items.length} items around F-9, Islamabad',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.primaryOpacity(0.60),
                        ),
                      ),
                    ],
                  ),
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
                      '● F-9 Live',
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
          ),

          // Bottom Selected Pin Preview Card
          Positioned(
            left: 12,
            right: 12,
            bottom: 20,
            child: Container(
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
                        alignment: Alignment.center,
                        child: Text(
                          selectedItem.emoji,
                          style: const TextStyle(fontSize: 28),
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
                                Text(
                                  selectedItem.sector,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.secondary,
                                  ),
                                ),
                                Text(
                                  '${selectedItem.distance} km',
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
                              selectedItem.title,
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
                                    text: formatPKR(selectedItem.price),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  TextSpan(
                                    text: '/day',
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
                        onPressed: () => onOpenWhatsApp(
                          WhatsAppSheetData(
                            owner: selectedItem.owner,
                            number: selectedItem.whatsapp,
                            itemTitle: selectedItem.title,
                          ),
                        ),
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
                          onPressed: () => appState.openItemDetail(
                            selectedItem.id,
                            fromScreen: AppScreen.map,
                          ),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _IslamabadVectorMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 400.0;
    final sy = size.height / 600.0;

    // Background fill
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppColors.background,
    );

    // Margalla Hills / E-7 band
    final hillsPath = Path()
      ..moveTo(0, 0)
      ..lineTo(400 * sx, 0)
      ..lineTo(400 * sx, 115 * sy)
      ..quadraticBezierTo(300 * sx, 138 * sy, 200 * sx, 112 * sy)
      ..quadraticBezierTo(100 * sx, 86 * sy, 0, 120 * sy)
      ..close();
    canvas.drawPath(
      hillsPath,
      Paint()..color = AppColors.secondaryOpacity(0.16),
    );

    // F-9 Fatima Jinnah Park
    final parkRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(135 * sx, 195 * sy, 130 * sx, 145 * sy),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      parkRect,
      Paint()..color = AppColors.secondaryOpacity(0.22),
    );
    canvas.drawRRect(
      parkRect,
      Paint()
        ..color = AppColors.secondaryOpacity(0.40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Main Islamabad Avenues (white roads)
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.butt;

    roadPaint.strokeWidth = 9 * sy;
    canvas.drawLine(Offset(0, 185 * sy), Offset(400 * sx, 185 * sy), roadPaint);

    roadPaint.strokeWidth = 10 * sy;
    canvas.drawLine(Offset(0, 355 * sy), Offset(400 * sx, 355 * sy), roadPaint);

    roadPaint.strokeWidth = 8 * sx;
    canvas.drawLine(Offset(125 * sx, 110 * sy), Offset(125 * sx, 600 * sy), roadPaint);

    roadPaint.strokeWidth = 9 * sx;
    canvas.drawLine(Offset(275 * sx, 110 * sy), Offset(275 * sx, 600 * sy), roadPaint);

    // Sector labels
    _drawLabel(canvas, 'E-7', Offset(275 * sx, 84 * sy), 11, FontWeight.w700, 0.70);
    _drawLabel(canvas, 'F-9 PARK', Offset(200 * sx, 268 * sy), 11, FontWeight.w800, 1.0);
    _drawLabel(canvas, 'F-10', Offset(62 * sx, 262 * sy), 12, FontWeight.w700, 0.55);
    _drawLabel(canvas, 'F-8', Offset(338 * sx, 262 * sy), 12, FontWeight.w700, 0.55);
    _drawLabel(canvas, 'F-7', Offset(345 * sx, 152 * sy), 11, FontWeight.w700, 0.55);
    _drawLabel(canvas, 'G-9', Offset(200 * sx, 442 * sy), 12, FontWeight.w700, 0.55);

    // User's Current Location Dot in F-9
    final userPos = Offset(195 * sx, 242 * sy);
    canvas.drawCircle(
      userPos,
      15,
      Paint()..color = AppColors.primaryOpacity(0.16),
    );
    canvas.drawCircle(userPos, 6.5, Paint()..color = Colors.white);
    canvas.drawCircle(userPos, 4.5, Paint()..color = AppColors.primary);
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset center,
    double fontSize,
    FontWeight weight,
    double opacity,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: fontSize,
          fontWeight: weight,
          color: AppColors.primaryOpacity(opacity),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
