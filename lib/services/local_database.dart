import '../models/rental_models.dart';
import '../models/sync_models.dart';
import 'local_database_io.dart'
    if (dart.library.html) 'local_database_web.dart' as impl;

/// Lightweight local storage contract for BaantLo offline-first support.
///
/// Design goals:
/// - Cache ONLY previously fetched text metadata (no image bytes, no map tiles).
/// - Keep storage small by capping synced cached listings ([maxCachedListings]).
/// - Store pending offline listings, profile edits, and unsent chat messages.
/// - Never store passwords, tokens, or sensitive auth credentials.
abstract class LocalDatabase {
  static const int maxCachedListings = 60;

  static LocalDatabase? _instance;

  static LocalDatabase get instance => _instance ??= impl.createLocalDatabase();

  static void setInstanceForTesting(LocalDatabase db) {
    _instance = db;
  }

  Future<void> init();

  Future<void> close();

  // ---------------------------------------------------------------------------
  // Listings (text-only, capped cache + pending offline creates/updates/deletes)
  // ---------------------------------------------------------------------------

  Future<List<RentalItem>> getAvailableListings({
    String? currentUserId,
    int? limit,
    int offset = 0,
  });

  Future<List<RentalItem>> getMyListings(String userId);

  Future<RentalItem?> getListingById(String id, {String? currentUserId});

  Future<List<RentalItem>> getPendingListings(String ownerId);

  Future<void> upsertListing(RentalItem item);

  /// Merges fetched server listings into SQLite without overwriting unsynced
  /// local changes, then prunes old synced cache entries past [maxCachedListings].
  Future<void> mergeServerListings(
    List<RentalItem> serverItems, {
    bool isOwnerSubset = false,
    String? ownerId,
  });

  /// Replaces a local `local_<uuid>` listing ID with the confirmed Supabase ID.
  Future<void> promoteLocalListingToRemote({
    required String localId,
    required RentalItem serverItem,
  });

  Future<void> deleteListingRow(String id);

  // ---------------------------------------------------------------------------
  // Cached User Profile (non-sensitive fields only + offline edit status)
  // ---------------------------------------------------------------------------

  Future<void> saveProfile(
    UserProfile profile, {
    String syncStatus = ProfileSyncStatus.synced,
  });

  Future<UserProfile?> getProfile(String userId);

  Future<String> getProfileSyncStatus(String userId);

  // ---------------------------------------------------------------------------
  // Offline Chat Pending Queue
  // ---------------------------------------------------------------------------

  Future<void> enqueueMessage(PendingChatMessage message);

  Future<List<PendingChatMessage>> getPendingMessages({String? chatId});

  Future<void> updatePendingMessage(PendingChatMessage message);

  Future<void> removePendingMessage(String messageId);

  // ---------------------------------------------------------------------------
  // Summary & Metadata
  // ---------------------------------------------------------------------------

  Future<int> getPendingChangeCount(String? userId);

  Future<String?> getMeta(String key);

  Future<void> setMeta(String key, String value);
}
