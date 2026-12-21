import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baantlo/widgets/home_banner_carousel.dart';

void main() {
  testWidgets(
      'HomeBannerCarousel auto-scrolls through all 3 slides and wires CTAs without overflow',
      (tester) async {
    int listTaps = 0;
    int browseTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 340,
              child: HomeBannerCarousel(
                onListItemTap: () => listTaps++,
                onBrowseNearbyTap: () => browseTaps++,
              ),
            ),
          ),
        ),
      ),
    );

    // Slide 1
    expect(find.text('LOCAL P2P RENTALS'), findsOneWidget);
    expect(find.text('Got unused gear at home?'), findsOneWidget);
    expect(find.text('Earn from idle items →'), findsOneWidget);

    await tester.tap(find.text('Earn from idle items →'));
    expect(listTaps, 1);

    // Auto-scroll to Slide 2 after 4s + 450ms animation
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('ISLAMABAD & RWP'), findsOneWidget);
    expect(find.text('Rent instead of buying'), findsOneWidget);
    await tester.tap(find.text('Browse nearby →'));
    expect(browseTaps, 1);

    // Auto-scroll to Slide 3 after 4s + 450ms animation
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('TRUSTED COMMUNITY'), findsOneWidget);
    expect(find.text('Jo paas hai, wo baant lo'), findsOneWidget);
    await tester.tap(find.text('Start sharing →'));
    expect(listTaps, 2);

    // Ensure disposing cleans up Timer.periodic without pending timer errors
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
