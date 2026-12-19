import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:baantlo/data/location_coordinates.dart';
import 'package:baantlo/models/rental_models.dart';

void main() {
  group('Rental models & helpers', () {
    test('formatPKR formats thousands with commas', () {
      expect(formatPKR(800), 'Rs 800');
      expect(formatPKR(3500), 'Rs 3,500');
      expect(formatPKR(125000), 'Rs 125,000');
    });

    test('RentalItem.fromMap parses Supabase row and ownership', () {
      final item = RentalItem.fromMap(
        {
          'id': 'item-1',
          'owner_id': 'user-123',
          'title': 'Cordless Drill',
          'category': 'tools',
          'price': 800,
          'price_unit': 'day',
          'location': 'F-10 Markaz',
          'image_urls': ['https://example.com/a.jpg'],
          'is_available': true,
          'profiles': {'full_name': 'Usman Tariq', 'phone': '+92 300 1234567'},
        },
        currentUserId: 'user-123',
      );

      expect(item.id, 'item-1');
      expect(item.isMine, isTrue);
      expect(item.owner, 'Usman Tariq');
      expect(item.imageUrls, ['https://example.com/a.jpg']);
    });

    test('BookingRecord.fromMap calculates days inclusively', () {
      final booking = BookingRecord.fromMap({
        'id': 'b-1',
        'item_id': 'item-1',
        'renter_id': 'r-1',
        'owner_id': 'o-1',
        'start_date': '2026-12-15',
        'end_date': '2026-12-17',
        'total_price': 2400,
        'status': 'pending',
      });

      expect(booking.days, 3);
      expect(booking.totalPrice, 2400);
      expect(booking.status, 'pending');
    });

    test('UserProfile.fromMap computes initials', () {
      final profile = UserProfile.fromMap({
        'id': 'u-1',
        'full_name': 'Ali Raza',
        'email': 'ali@example.com',
        'phone': '+92 301 0000000',
        'sector': 'F-9, Islamabad',
      });

      expect(profile.initials, 'AR');
      expect(profile.sector, 'F-9, Islamabad');
    });

    test('RentalItem.fromMap parses optional latitude and longitude', () {
      final item = RentalItem.fromMap({
        'id': 'item-2',
        'owner_id': 'user-1',
        'title': 'DSLR Camera',
        'category': 'devices',
        'price': 2500,
        'location': 'F-10, Islamabad',
        'latitude': 33.6938,
        'longitude': 73.0124,
      });

      expect(item.latitude, closeTo(33.6938, 0.0001));
      expect(item.longitude, closeTo(73.0124, 0.0001));
    });

    test('LocationCoordinates resolves sectors and nearest area accurately', () {
      final f10 = LocationCoordinates.lookupSector('F-10 Markaz, Islamabad');
      expect(f10, isNotNull);
      expect(f10!.latitude, closeTo(33.6938, 0.001));

      final nearest = LocationCoordinates.nearestAreaName(
        const LatLng(33.7001, 73.0251),
      );
      expect(nearest, 'F-9, Islamabad');

      final explicit = LocationCoordinates.resolveForItem(
        latitude: 33.65,
        longitude: 73.05,
        sector: 'F-9, Islamabad',
      );
      expect(explicit.latitude, closeTo(33.65, 0.0001));
      expect(explicit.longitude, closeTo(73.05, 0.0001));

      final pct = LocationCoordinates.toLegacyPercent(f10);
      expect(pct.mapX, inInclusiveRange(8.0, 92.0));
      expect(pct.mapY, inInclusiveRange(8.0, 92.0));
    });
  });
}
