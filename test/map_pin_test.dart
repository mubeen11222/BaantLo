import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baantlo/theme/app_theme.dart';
import 'package:baantlo/widgets/map_item_pin.dart';
import 'package:baantlo/widgets/listing_icons.dart';

void main() {
  group('categoryIconFor', () {
    test('maps expected categories and fallback cleanly', () {
      expect(categoryIconFor('tools'), Icons.handyman_rounded);
      expect(categoryIconFor('cars'), Icons.directions_car_rounded);
      expect(categoryIconFor('cameras'), Icons.photo_camera_rounded);
      expect(categoryIconFor('devices'), Icons.photo_camera_rounded);
      expect(categoryIconFor('electronics'), Icons.devices_rounded);
      expect(categoryIconFor('speakers'), Icons.speaker_rounded);
      expect(categoryIconFor('audio'), Icons.speaker_rounded);
      expect(categoryIconFor('camping'), Icons.festival_rounded);
      expect(categoryIconFor('sports'), Icons.sports_soccer_rounded);
      expect(categoryIconFor('ladders'), Icons.home_repair_service_rounded);
      expect(categoryIconFor('something_unknown'), Icons.inventory_2_rounded);
    });
  });

  group('MapItemPin widget', () {
    testWidgets('uses #173F35 bg & #F4F5EF icon when unselected and no price text',
        (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: MapItemPin(
                category: 'tools',
                isSelected: false,
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.handyman_rounded);
      expect(icon.color, AppColors.background);

      final container =
          tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, AppColors.primary);
      expect(decoration.shape, BoxShape.circle);

      final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(scale.scale, 1.0);
      expect(find.byType(Text), findsNothing);

      await tester.tap(find.byType(MapItemPin));
      expect(tapped, isTrue);
    });

    testWidgets('uses #F2B66D bg, #173F35 icon & ~1.2x scale when selected',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: MapItemPin(
                category: 'cars',
                isSelected: true,
                onTap: () {},
              ),
            ),
          ),
        ),
      );

      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.directions_car_rounded);
      expect(icon.color, AppColors.primary);

      final container =
          tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, AppColors.accent);

      final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(scale.scale, closeTo(1.2, 0.01));
    });
  });
}
