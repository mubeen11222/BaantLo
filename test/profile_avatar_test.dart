import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baantlo/models/rental_models.dart';
import 'package:baantlo/widgets/user_avatar.dart';

void main() {
  group('AvatarPresets & UserAvatar', () {
    test('AvatarPresets.match resolves valid preset schemes only', () {
      for (final preset in AvatarPresets.all) {
        final matched = AvatarPresets.match(preset.storageValue);
        expect(matched, isNotNull);
        expect(matched!.id, preset.id);
      }
      expect(AvatarPresets.match('https://example.com/a.jpg'), isNull);
      expect(AvatarPresets.match('preset:unknown'), isNull);
      expect(AvatarPresets.match(''), isNull);
      expect(AvatarPresets.match(null), isNull);
    });

    testWidgets('renders initials and edit camera badge when no photo is set',
        (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: UserAvatar(
                avatarUrl: null,
                initials: 'AR',
                showEditBadge: true,
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('AR'), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
      await tester.tap(find.byType(UserAvatar));
      expect(tapped, isTrue);
    });

    testWidgets('renders curated preset icon when avatarUrl uses preset scheme',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: UserAvatar(
                avatarUrl: 'preset:maker',
                initials: 'AR',
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.handyman_rounded), findsOneWidget);
      expect(find.text('AR'), findsNothing);
    });

    testWidgets('shows upload spinner and blocks taps while uploading',
        (tester) async {
      bool tapped = false;
      // 1x1 transparent PNG
      final pngBytes = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: UserAvatar(
                avatarUrl: null,
                previewBytes: pngBytes,
                initials: 'AR',
                isUploading: true,
                showEditBadge: true,
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt_rounded), findsNothing);
      await tester.tap(find.byType(UserAvatar));
      expect(tapped, isFalse);
    });

    test('RentalItem.fromMap preserves joined owner avatar_url', () {
      final item = RentalItem.fromMap(
        {
          'id': 'item-1',
          'owner_id': 'owner-1',
          'title': 'Shovel',
          'category': 'tools',
          'price': 500,
          'location': 'E-9, Islamabad',
          'profiles': {
            'full_name': 'Ahsan',
            'phone': '03259503868',
            'avatar_url': 'https://example.supabase.co/storage/v1/object/public/listing-images/owner-1/avatar.jpg',
          },
        },
        currentUserId: 'renter-1',
      );

      expect(item.owner, 'Ahsan');
      expect(
        item.ownerAvatarUrl,
        'https://example.supabase.co/storage/v1/object/public/listing-images/owner-1/avatar.jpg',
      );
    });
  });
}
