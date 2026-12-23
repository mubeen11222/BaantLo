import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/rental_models.dart';
import 'supabase_service.dart';

class ListingService {
  final SupabaseClient _client = SupabaseService.client;

  Future<List<RentalItem>> fetchAvailableItems() async {
    final uid = SupabaseService.currentUserId;
    dynamic rows;
    try {
      rows = await _client
          .from('items')
          .select(uid == null ? '*, profiles:owner_id(full_name)' : '*, profiles:owner_id(full_name, phone)')
          .eq('is_available', true)
          .order('created_at', ascending: false);
    } on PostgrestException catch (e) {
      if (e.code == '42501' || e.code == 'PGRST200') {
        rows = await _client
            .from('items')
            .select('*')
            .eq('is_available', true)
            .order('created_at', ascending: false);
      } else {
        rethrow;
      }
    }

    return (rows as List)
        .map((row) => RentalItem.fromMap(
              row as Map<String, dynamic>,
              currentUserId: uid,
            ))
        .toList();
  }

  Future<List<RentalItem>> fetchMyListings(String userId) async {
    dynamic rows;
    try {
      rows = await _client
          .from('items')
          .select('*, profiles:owner_id(full_name, phone)')
          .eq('owner_id', userId)
          .order('created_at', ascending: false);
    } on PostgrestException catch (e) {
      if (e.code == '42501' || e.code == 'PGRST200') {
        rows = await _client
            .from('items')
            .select('*')
            .eq('owner_id', userId)
            .order('created_at', ascending: false);
      } else {
        rethrow;
      }
    }

    return (rows as List)
        .where((row) => row['archived_at'] == null)
        .map((row) => RentalItem.fromMap(
              row as Map<String, dynamic>,
              currentUserId: userId,
            ))
        .toList();
  }

  Future<RentalItem> fetchItemById(String itemId) async {
    final uid = SupabaseService.currentUserId;
    Map<String, dynamic> row;
    try {
      row = await _client
          .from('items')
          .select(uid == null ? '*, profiles:owner_id(full_name)' : '*, profiles:owner_id(full_name, phone)')
          .eq('id', itemId)
          .single();
    } on PostgrestException catch (e) {
      if (e.code == '42501' || e.code == 'PGRST200') {
        row = await _client
            .from('items')
            .select('*')
            .eq('id', itemId)
            .single();
      } else {
        rethrow;
      }
    }

    return RentalItem.fromMap(row, currentUserId: uid);
  }

  /// Ensures the authenticated user's profile row exists before creating an
  /// item, avoiding foreign-key failures (23503) if the signup trigger missed.
  Future<void> _ensureOwnerProfile(String uid) async {
    try {
      final user = SupabaseService.currentUser;
      final existing = await _client
          .from('profiles')
          .select('id')
          .eq('id', uid)
          .maybeSingle();
      if (existing != null) return;

      final metaName =
          user?.userMetadata?['full_name']?.toString().trim() ?? '';
      await _client.from('profiles').upsert(
        {
          'id': uid,
          'full_name': metaName.isNotEmpty ? metaName : 'BaantLo Member',
          'email': user?.email ?? '',
          'sector': 'F-9, Islamabad',
        },
        onConflict: 'id',
        ignoreDuplicates: true,
      );
    } catch (_) {
      // Ignore here; actual insert will surface any real permission error.
    }
  }

  /// Removes a column name referenced by PostgREST PGRST204 / Postgres 42703
  /// when optional migrations have not been executed yet in Supabase.
  String? _extractMissingColumn(PostgrestException e) {
    final msg = e.message;
    final pgrstMatch =
        RegExp(r"Could not find the '([^']+)' column").firstMatch(msg);
    if (pgrstMatch != null) return pgrstMatch.group(1);

    final pgMatch =
        RegExp(r'column "?([a-zA-Z0-9_]+)"? of relation').firstMatch(msg);
    if (pgMatch != null) return pgMatch.group(1);
    return null;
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
    double? latitude,
    double? longitude,
  }) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to publish a listing.');
    }

    await _ensureOwnerProfile(uid);

    final payload = <String, dynamic>{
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
      'latitude': ?latitude,
      'longitude': ?longitude,
    };

    const optionalColumns = {'condition', 'latitude', 'longitude', 'emoji', 'map_x', 'map_y'};
    for (int attempt = 0; attempt < 5; attempt++) {
      try {
        final inserted = await _client
            .from('items')
            .insert(payload)
            .select('*, profiles:owner_id(full_name, phone)')
            .single();
        return RentalItem.fromMap(inserted, currentUserId: uid);
      } on PostgrestException catch (e) {
        if (e.code == 'PGRST204' || e.code == '42703') {
          final missing = _extractMissingColumn(e);
          if (missing != null &&
              optionalColumns.contains(missing) &&
              payload.containsKey(missing)) {
            payload.remove(missing);
            continue;
          }
        }
        rethrow;
      }
    }

    final inserted = await _client
        .from('items')
        .insert(payload)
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
    double? mapX,
    double? mapY,
    double? latitude,
    double? longitude,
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
      'map_x': ?mapX,
      'map_y': ?mapY,
      'latitude': ?latitude,
      'longitude': ?longitude,
    };

    const optionalColumns = {'condition', 'latitude', 'longitude', 'map_x', 'map_y'};
    for (int attempt = 0; attempt < 5; attempt++) {
      try {
        final updated = await _client
            .from('items')
            .update(payload)
            .eq('id', itemId)
            .eq('owner_id', uid)
            .select('*, profiles:owner_id(full_name, phone)')
            .single();
        return RentalItem.fromMap(updated, currentUserId: uid);
      } on PostgrestException catch (e) {
        if (e.code == 'PGRST204' || e.code == '42703') {
          final missing = _extractMissingColumn(e);
          if (missing != null &&
              optionalColumns.contains(missing) &&
              payload.containsKey(missing)) {
            payload.remove(missing);
            continue;
          }
        }
        rethrow;
      }
    }

    final updated = await _client
        .from('items')
        .update(payload)
        .eq('id', itemId)
        .eq('owner_id', uid)
        .select('*, profiles:owner_id(full_name, phone)')
        .single();

    return RentalItem.fromMap(updated, currentUserId: uid);
  }

  Future<void> setItemAvailability({
    required String itemId,
    required bool isAvailable,
  }) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return;

    await _client
        .from('items')
        .update({'is_available': isAvailable})
        .eq('id', itemId)
        .eq('owner_id', uid);
  }

  Future<String> deleteListing(String itemId) async {
    final uid = SupabaseService.currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to delete your listing.');
    }

    // Never fall back to a cascading DELETE on older databases.
    return await _client.rpc<String>('remove_listing', params: {'listing_id': itemId});
  }
}
