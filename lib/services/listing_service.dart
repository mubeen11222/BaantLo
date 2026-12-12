import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/rental_models.dart';
import 'supabase_service.dart';

class ListingService {
  final SupabaseClient _client = SupabaseService.client;

  Future<List<RentalItem>> fetchAvailableItems() async {
    final uid = SupabaseService.currentUserId;
    final rows = await _client
        .from('items')
        .select('*, profiles:owner_id(full_name, phone)')
        .eq('is_available', true)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((row) => RentalItem.fromMap(
              row as Map<String, dynamic>,
              currentUserId: uid,
            ))
        .toList();
  }

  Future<List<RentalItem>> fetchMyListings(String userId) async {
    final rows = await _client
        .from('items')
        .select('*, profiles:owner_id(full_name, phone)')
        .eq('owner_id', userId)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((row) => RentalItem.fromMap(
              row as Map<String, dynamic>,
              currentUserId: userId,
            ))
        .toList();
  }

  Future<RentalItem> fetchItemById(String itemId) async {
    final uid = SupabaseService.currentUserId;
    final row = await _client
        .from('items')
        .select('*, profiles:owner_id(full_name, phone)')
        .eq('id', itemId)
        .single();

    return RentalItem.fromMap(row, currentUserId: uid);
  }

  Future<RentalItem> createListing({
    required String title,
    required String description,
    required String category,
    required int price,
    String priceUnit = 'day',
    required String location,
    required List<String> imageUrls,
    String condition = 'Like New',
    String emoji = '📦',
    double mapX = 50,
    double mapY = 50,
  }) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to publish a listing.');
    }

    final inserted = await _client
        .from('items')
        .insert({
          'owner_id': uid,
          'title': title.trim(),
          'description': description.trim(),
          'category': category,
          'price': price,
          'price_unit': priceUnit,
          'location': location.trim(),
          'image_urls': imageUrls,
          'is_available': true,
          'condition': condition,
          'emoji': emoji,
          'map_x': mapX,
          'map_y': mapY,
        })
        .select('*, profiles:owner_id(full_name, phone)')
        .single();

    return RentalItem.fromMap(inserted, currentUserId: uid);
  }

  Future<RentalItem> updateListing({
    required String itemId,
    required String title,
    required String description,
    required String category,
    required int price,
    required String location,
    required bool isAvailable,
    String condition = 'Good',
    List<String>? imageUrls,
  }) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to edit your listing.');
    }

    final payload = <String, dynamic>{
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'price': price,
      'location': location.trim(),
      'is_available': isAvailable,
      'condition': condition,
      'image_urls': ?imageUrls,
    };

    final updated = await _client
        .from('items')
        .update(payload)
        .eq('id', itemId)
        .eq('owner_id', uid)
        .select('*, profiles:owner_id(full_name, phone)')
        .single();

    return RentalItem.fromMap(updated, currentUserId: uid);
  }

  Future<void> deleteListing(String itemId) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to delete your listing.');
    }

    await _client
        .from('items')
        .delete()
        .eq('id', itemId)
        .eq('owner_id', uid);
  }
}
