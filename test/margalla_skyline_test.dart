import 'package:baantlo/widgets/margalla_skyline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Margalla artwork scales to the available header width', (
    tester,
  ) async {
    for (final width in [320.0, 390.0, 440.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: width,
              height: width * .4,
              child: const MargallaSkyline(),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(MargallaSkyline)),
        Size(width, width * .4),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
