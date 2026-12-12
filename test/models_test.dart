import 'package:flutter_test/flutter_test.dart';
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
  });
}
