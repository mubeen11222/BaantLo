import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baantlo/data/listing_photos.dart';
import 'package:baantlo/models/rental_models.dart';
import 'package:baantlo/widgets/item_card.dart';
import 'package:baantlo/widgets/listing_icons.dart';
import 'package:baantlo/widgets/map_item_pin.dart';

void main() {
  group('listing_photos & RentalItem photo resolution', () {
    test('ownerPhotos strips legacy stock paths and assets/listings entries', () {
      final result = ownerPhotos([
        'assets/dig.jpg',
        'assets/drill.jpeg',
        'assets/listings/gopro.jpg',
        'https://example.supabase.co/storage/v1/object/public/listing-images/u1/real.jpg',
        '  ',
      ]);
      expect(result, [
        'https://example.supabase.co/storage/v1/object/public/listing-images/u1/real.jpg',
      ]);
    });

    test('replaces legacy mismatched photos with matched catalog reference photo', () {
      final canon = RentalItem.fromMap({
        'id': '1',
        'title': 'Canon EOS DSLR + 50mm Lens',
        'category': 'devices',
        'price': 3500,
        'location': 'E-7, Islamabad',
        'image_urls': ['assets/dig.jpg'],
      });
      expect(canon.ownerImageUrls, isEmpty);
      expect(canon.usesReferencePhoto, isTrue);
      expect(canon.primaryImageUrl, 'assets/listings/canon.jpg');
      expect(canon.referencePhotoCredit, isNotNull);

      final drill = RentalItem.fromMap({
        'id': '2',
        'title': 'Bosch Cordless Drill Kit',
        'category': 'tools',
        'price': 800,
        'location': 'F-10, Islamabad',
        'image_urls': ['assets/drill.jpeg'],
      });
      expect(drill.usesReferencePhoto, isTrue);
      expect(drill.primaryImageUrl, 'assets/listings/drill.jpg');
    });

    test('genuine owner uploads always take priority over reference photos', () {
      final owned = RentalItem.fromMap({
        'id': '3',
        'title': 'GoPro Hero 11',
        'category': 'devices',
        'price': 2500,
        'location': 'F-8, Islamabad',
        'image_urls': ['https://cdn.example.com/owner-gopro.jpg'],
      });
      expect(owned.usesReferencePhoto, isFalse);
      expect(owned.displayImageUrls, ['https://cdn.example.com/owner-gopro.jpg']);
      expect(owned.referencePhotoCredit, isNull);
    });

    test('unknown custom items get no mismatched stock photo', () {
      final custom = RentalItem.fromMap({
        'id': '4',
        'title': 'Vintage Polaroid Instant Camera',
        'category': 'devices',
        'price': 1500,
        'location': 'F-6, Islamabad',
        'image_urls': [],
      });
      expect(custom.usesReferencePhoto, isFalse);
      expect(custom.displayImageUrls, isEmpty);
      expect(custom.primaryImageUrl, isNull);
    });

    test('every catalog reference photo asset exists on disk', () {
      const catalogSamples = [
        ('devices', 'GoPro Hero 11'),
        ('devices', 'Canon EOS DSLR + 50mm Lens'),
        ('cars', 'Honda CG 125 Bike'),
        ('cars', 'Honda City 2022 Automatic'),
        ('tools', 'Bosch Cordless Drill Kit'),
        ('tools', 'High-Pressure Car Washer'),
        ('audio', 'Sony WH-1000XM5 Headphones'),
        ('audio', 'Epson Full HD Projector'),
        ('camping', '4-Person Waterproof Tent'),
        ('camping', 'Mountain Bike (21-Speed)'),
        ('ladders', '12ft Aluminum Extension Ladder'),
        ('ladders', 'Carpet Steam Cleaner'),
      ];
      for (final (cat, title) in catalogSamples) {
        final key = referencePhoto(title, cat);
        expect(key, isNotNull, reason: 'Expected photo key for $title');
        final path = photoAsset(key!);
        expect(
          File(path).existsSync(),
          isTrue,
          reason: 'Missing bundled asset file at $path',
        );
      }
    });
  });

  group('listingIconFor & MapItemPin subject icons', () {
    test('distinguishes item-specific icons within shared categories', () {
      expect(
        listingIconFor('Mountain Bike (21-Speed)', 'camping'),
        Icons.pedal_bike_rounded,
      );
      expect(
        listingIconFor('Honda CG 125 Bike', 'cars'),
        Icons.two_wheeler_rounded,
      );
      expect(
        listingIconFor('GoPro Hero 11', 'devices'),
        Icons.videocam_rounded,
      );
      expect(
        listingIconFor('Canon EOS DSLR + 50mm Lens', 'devices'),
        Icons.photo_camera_rounded,
      );
      expect(
        listingIconFor('Epson Full HD Projector', 'audio'),
        Icons.slideshow_rounded,
      );
      expect(
        listingIconFor('Sony WH-1000XM5 Headphones', 'audio'),
        Icons.headphones_rounded,
      );
      expect(
        listingIconFor('High-Pressure Car Washer', 'tools'),
        Icons.local_car_wash_rounded,
      );
      expect(
        listingIconFor('Carpet Steam Cleaner', 'ladders'),
        Icons.cleaning_services_rounded,
      );
      expect(
        listingIconFor('12ft Aluminum Extension Ladder', 'ladders'),
        Icons.stairs_rounded,
      );
    });

    testWidgets('MapItemPin renders subject-specific icon when title is provided',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: MapItemPin(
                category: 'cars',
                title: 'Honda CG 125 Bike',
                isSelected: false,
                onTap: () {},
              ),
            ),
          ),
        ),
      );

      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.two_wheeler_rounded);
    });

    testWidgets('RentalItemCard labels sample reference photos clearly',
        (tester) async {
      final sampleItem = RentalItem.fromMap({
        'id': '10',
        'title': 'Epson Full HD Projector',
        'category': 'audio',
        'price': 1800,
        'location': 'G-9, Islamabad',
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 180,
              height: 240,
              child: RentalItemCard(
                item: sampleItem,
                distanceKm: 1.2,
                onTap: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Sample photo'), findsOneWidget);
      expect(find.text('Epson Full HD Projector'), findsOneWidget);
    });
  });
}
