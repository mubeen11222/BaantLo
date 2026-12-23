import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/rental_models.dart';
import 'supabase_service.dart';

class BookingService {
  final SupabaseClient _client = SupabaseService.client;

  Future<bool> hasDateConflict({
    required String itemId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final startStr = _dateOnly(startDate);
    final endStr = _dateOnly(endDate);

    final conflicts = await _client
        .from('bookings')
        .select('id')
        .eq('item_id', itemId)
        .inFilter('status', ['pending', 'accepted'])
        .lte('start_date', endStr)
        .gte('end_date', startStr)
        .limit(1);

    return (conflicts as List).isNotEmpty;
  }

  Future<BookingRecord> createBooking({
    required RentalItem item,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to request a booking.');
    }
    if (item.ownerId == uid) {
      throw Exception('You cannot book your own listing.');
    }

    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final startOnly = DateTime(startDate.year, startDate.month, startDate.day);
    final endOnly = DateTime(endDate.year, endDate.month, endDate.day);

    if (startOnly.isBefore(todayOnly)) {
      throw Exception('Start date cannot be in the past.');
    }
    if (endOnly.isBefore(startOnly)) {
      throw Exception('End date must be on or after the start date.');
    }

    final hasConflict = await hasDateConflict(
      itemId: item.id,
      startDate: startOnly,
      endDate: endOnly,
    );
    if (hasConflict) {
      throw Exception('These dates overlap with an existing booking.');
    }

    final days = endOnly.difference(startOnly).inDays + 1;
    final estimatedTotal = item.price * days;

    final inserted = await _client
        .from('bookings')
        .insert({
          'item_id': item.id,
          'renter_id': uid,
          'owner_id': item.ownerId,
          'start_date': _dateOnly(startOnly),
          'end_date': _dateOnly(endOnly),
          'total_price': estimatedTotal,
          'status': 'pending',
        })
        .select(
          '*, items:item_id(title, category, emoji, image_urls), renter:renter_id(full_name), owner:owner_id(full_name)',
        )
        .single();

    return BookingRecord.fromMap(inserted);
  }

  Future<List<BookingRecord>> fetchMyBookings() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return [];

    final rows = await _client
        .from('bookings')
        .select(
          '*, items:item_id(title, category, emoji, image_urls), renter:renter_id(full_name), owner:owner_id(full_name)',
        )
        .eq('renter_id', uid)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((r) => BookingRecord.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  Future<List<BookingRecord>> fetchIncomingRequests() async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return [];

    final rows = await _client
        .from('bookings')
        .select(
          '*, items:item_id(title, category, emoji, image_urls), renter:renter_id(full_name), owner:owner_id(full_name)',
        )
        .eq('owner_id', uid)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((r) => BookingRecord.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  Future<BookingRecord> updateBookingStatus({
    required String bookingId,
    required String status,
  }) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to update bookings.');
    }

    final updated = await _client
        .from('bookings')
        .update({'status': status})
        .eq('id', bookingId)
        .select(
          '*, items:item_id(title, category, emoji, image_urls), renter:renter_id(full_name), owner:owner_id(full_name)',
        )
        .single();

    return BookingRecord.fromMap(updated);
  }

  String _dateOnly(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
