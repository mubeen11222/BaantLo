import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The skyline uses the same 410 x 164 drawing coordinates at every width.
class MargallaSkyline extends StatelessWidget {
  const MargallaSkyline({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: CustomPaint(painter: _SkyPainter(), size: Size(410, 164)),
    );
  }
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 410, size.height / 164);
    final paint = Paint();
    void shape(Color color, List<double> points) {
      final path = Path()..moveTo(points[0], points[1]);
      for (int i = 2; i < points.length; i += 2) {
        path.lineTo(points[i], points[i + 1]);
      }
      canvas.drawPath(path..close(), paint..color = color);
    }

    void bar(double x, double y, double w, double h, Color color) {
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint..color = color);
    }

    canvas.drawCircle(
      const Offset(318, 63),
      42,
      paint..color = AppColors.accent,
    );
    shape(AppColors.distantHills, [
      112,
      140,
      192,
      89,
      214,
      91,
      238,
      73,
      259,
      85,
      296,
      56,
      329,
      80,
      354,
      74,
      375,
      52,
      394,
      60,
      410,
      43,
      410,
      164,
      75,
      164,
    ]);
    shape(AppColors.middleHills, [
      102,
      154,
      171,
      126,
      211,
      119,
      248,
      93,
      267,
      100,
      299,
      81,
      322,
      89,
      345,
      85,
      372,
      89,
      410,
      64,
      410,
      164,
      102,
      164,
    ]);
    shape(AppColors.nearHills, [
      0,
      95,
      34,
      107,
      70,
      102,
      138,
      132,
      204,
      121,
      232,
      105,
      270,
      112,
      306,
      107,
      354,
      99,
      410,
      79,
      410,
      164,
      0,
      164,
    ]);
    final line = Paint()
      ..color = AppColors.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(213, 30)
        ..relativeQuadraticBezierTo(5, -2, 9, 4)
        ..relativeQuadraticBezierTo(0, -6, 7, -7)
        ..moveTo(241, 17)
        ..relativeQuadraticBezierTo(4, -1, 7, 3)
        ..relativeQuadraticBezierTo(2, -5, 6, -5)
        ..moveTo(198, 47)
        ..relativeQuadraticBezierTo(4, 0, 6, 4)
        ..relativeQuadraticBezierTo(1, -4, 6, -5),
      line,
    );
    for (final x in [266.0, 350.0]) {
      shape(AppColors.mosqueLight, [x - 3, 134, x, 50, x + 3, 134]);
      bar(x - 3, 68, 6, 3, AppColors.mosqueLight);
    }
    shape(AppColors.cream, [231, 128, 307, 71, 386, 128]);
    shape(AppColors.mosqueShade, [307, 71, 341, 128, 386, 128]);
    shape(AppColors.mosqueLight, [307, 71, 263, 128, 278, 128]);
    shape(AppColors.primary, [278, 128, 307, 86, 334, 128]);
    canvas.drawPath(
      Path()
        ..moveTo(285, 127)
        ..lineTo(307, 93)
        ..lineTo(328, 127)
        ..moveTo(290, 127)
        ..lineTo(307, 100)
        ..lineTo(323, 127),
      line
        ..color = AppColors.distantHills
        ..strokeWidth = 1,
    );
    for (final x in [234.0, 382.0]) {
      shape(AppColors.cream, [x - 4, 138, x, 27, x + 4, 138]);
      bar(x - 4, 55, 8, 3, AppColors.cream);
      bar(x - 4, 60, 8, 2, AppColors.cream);
    }
    bar(220, 126, 173, 9, AppColors.cream);
    canvas.drawPath(
      Path()
        ..moveTo(0, 119)
        ..quadraticBezierTo(95, 133, 188, 124)
        ..quadraticBezierTo(281, 115, 410, 127)
        ..lineTo(410, 164)
        ..lineTo(0, 164)
        ..close(),
      paint..color = AppColors.primary,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkyPainter oldDelegate) => false;
}

class MargallaHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  const MargallaHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Fraunces',
                    fontWeight: FontWeight.w600,
                    fontSize: 26,
                    height: 1.15,
                    color: AppColors.cream,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.mosqueLight,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
