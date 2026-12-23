import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/rental_models.dart';
import '../models/sync_models.dart';
import 'local_database.dart';

LocalDatabase createLocalDatabase() => WebLocalDatabase();

/// Lightweight browser persistence matching the SQLite contract for Chrome/Web
/// using `SharedPreferences` JSON keys (text only, no image bytes).
class WebLocalDatabase implements LocalDatabase {
  static const String _kListings = 'baantlo_lite_listings';
  static const String _kProfiles = 'baantlo_lite_profiles';
  static const String _kPendingMsgs = 'baantlo_lite_pending_messages';
  static const String _kMeta = 'baantlo_lite_meta';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _store async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<void> init() async {
    await _store;
  }

  @override
  Future<void> close() async {}

  Future<List<Map<String, dynamic>>> _readList(String key) async {
    final prefs = await _store;
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> _writeList(String key, List<Map<String, dynamic>> list) async {
    final prefs = await _store;
    await prefs.setString(key, jsonEncode(list));
  }

  // ---------------------------------------------------------------------------
  // Listings
  // ---------------------------------------------------------------------------

  @override
  Future<List<RentalItem>> getAvailableListings({
    String? currentUserId,
    int? limit,
    int offset = 0,
  }) async {
    final rows = await _readList(_kListings);
    final items = rows
        .where((r) => (r['is_available'] == 1) && (r['is_deleted'] != 1))
        .map((r) => RentalItem.fromLocalMap(r, currentUserId: currentUserId))
        .toList();
    items.sort((a, b) =>
        (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    if (limit == null) return items;
    if (offset >= items.length) return const [];
    final end = (offset + limit).clamp(0, items.length);
    return items.sublist(offset, end);
  }

  @override
  Future<List<RentalItem>> getMyListings(String userId) async {
    final rows = await _readList(_kListings);
    final items = rows
        .where((r) => r['owner_id'] == userId && r['is_deleted'] != 1)
        .map((r) => RentalItem.fromLocalMap(r, currentUserId: userId))
        .toList();
    items.sort((a, b) =>
        (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    return items;
  }

  @override
  Future<RentalItem?> getListingById(String id, {String? currentUserId}) async {
    final rows = await _readList(_kListings);
    for (final r in rows) {
      if (r['id'] == id || r['remote_id'] == id) {
        return RentalItem.fromLocalMap(r, currentUserId: currentUserId);
      }
    }
    return null;
  }

  @override
  Future<List<RentalItem>> getPendingListings(String ownerId) async {
    final rows = await _readList(_kListings);
    final items = rows
        .where((r) =>
            r['owner_id'] == ownerId &&
            (r['sync_status'] ?? ListingSyncStatus.synced) !=
                ListingSyncStatus.synced)
        .map((r) => RentalItem.fromLocalMap(r, currentUserId: ownerId))
        .toList();
    items.sort((a, b) => (a.localUpdatedAt ?? DateTime(0))
        .compareTo(b.localUpdatedAt ?? DateTime(0)));
    return items;
  }

  @override
  Future<void> upsertListing(RentalItem item) async {
    final rows = await _readList(_kListings);
    final idx = rows.indexWhere((r) => r['id'] == item.id);
    if (idx == -1) {
      rows.add(item.toLocalMap());
    } else {
      rows[idx] = item.toLocalMap();
    }
    await _writeList(_kListings, rows);
  }

  @override
  Future<void> mergeServerListings(
    List<RentalItem> serverItems, {
    bool isOwnerSubset = false,
    String? ownerId,
  }) async {
    final rows = await _readList(_kListings);

    for (final serverItem in serverItems) {
      final idx = rows.indexWhere(
        (r) => r['id'] == serverItem.id || r['remote_id'] == serverItem.id,
      );
      if (idx != -1) {
        final status =
            rows[idx]['sync_status']?.toString() ?? ListingSyncStatus.synced;
        final isDeleted = rows[idx]['is_deleted'] == 1;
        if (status != ListingSyncStatus.synced || isDeleted) continue;
      }
      final map = serverItem
          .copyWith(
            remoteId: serverItem.id,
            syncStatus: ListingSyncStatus.synced,
          )
          .toLocalMap();
      if (idx == -1) {
        rows.add(map);
      } else {
        rows[idx] = map;
      }
    }

    if (isOwnerSubset && ownerId != null) {
      final serverIds = serverItems.map((e) => e.id).toSet();
      rows.removeWhere((row) {
        final id = row['id']?.toString() ?? '';
        final status =
            row['sync_status']?.toString() ?? ListingSyncStatus.synced;
        return row['owner_id'] == ownerId &&
            status == ListingSyncStatus.synced &&
            !id.startsWith('local_') &&
            !serverIds.contains(id);
      });
    }

    // Cap synced cache at LocalDatabase.maxCachedListings.
    final pending = rows
        .where((r) =>
            (r['sync_status'] ?? ListingSyncStatus.synced) !=
                ListingSyncStatus.synced ||
            r['is_deleted'] == 1)
        .toList();
    final synced = rows
        .where((r) =>
            (r['sync_status'] ?? ListingSyncStatus.synced) ==
                ListingSyncStatus.synced &&
            r['is_deleted'] != 1)
        .toList()
      ..sort((a, b) =>
          (b['created_at']?.toString() ?? '').compareTo(a['created_at']?.toString() ?? ''));

    final cappedSynced = synced.length > LocalDatabase.maxCachedListings
        ? synced.sublist(0, LocalDatabase.maxCachedListings)
        : synced;

    await _writeList(_kListings, [...pending, ...cappedSynced]);
  }

  @override
  Future<void> promoteLocalListingToRemote({
    required String localId,
    required RentalItem serverItem,
  }) async {
    final rows = await _readList(_kListings);
    rows.removeWhere((r) => r['id'] == localId || r['id'] == serverItem.id);
    rows.add(
      serverItem
          .copyWith(
            remoteId: serverItem.id,
            syncStatus: ListingSyncStatus.synced,
            localUpdatedAt: DateTime.now().toUtc(),
            serverUpdatedAt: serverItem.serverUpdatedAt ?? DateTime.now().toUtc(),
          )
          .toLocalMap(),
    );
    await _writeList(_kListings, rows);
  }

  @override
  Future<void> deleteListingRow(String id) async {
    final rows = await _readList(_kListings);
    rows.removeWhere((r) => r['id'] == id || r['remote_id'] == id);
    await _writeList(_kListings, rows);
  }

  // ---------------------------------------------------------------------------
  // User Profile
  // ---------------------------------------------------------------------------

  @override
  Future<void> saveProfile(
    UserProfile profile, {
    String syncStatus = ProfileSyncStatus.synced,
  }) async {
    final rows = await _readList(_kProfiles);
    final map = profile.toLocalMap();
    map['sync_status'] = syncStatus;
    final idx = rows.indexWhere((r) => r['id'] == profile.id);
    if (idx == -1) {
      rows.add(map);
    } else {
      rows[idx] = map;
    }
    await _writeList(_kProfiles, rows);
  }

  @override
  Future<UserProfile?> getProfile(String userId) async {
    final rows = await _readList(_kProfiles);
    for (final r in rows) {
      if (r['id'] == userId) return UserProfile.fromMap(r);
    }
    return null;
  }

  @override
  Future<String> getProfileSyncStatus(String userId) async {
    final rows = await _readList(_kProfiles);
    for (final r in rows) {
      if (r['id'] == userId) {
        return r['sync_status']?.toString() ?? ProfileSyncStatus.synced;
      }
    }
    return ProfileSyncStatus.synced;
  }

  // ---------------------------------------------------------------------------
  // Offline Chat Pending Queue
  // ---------------------------------------------------------------------------

  @override
  Future<void> enqueueMessage(PendingChatMessage message) async {
    final rows = await _readList(_kPendingMsgs);
    if (rows.any((r) => r['id'] == message.id)) return; // Prevent duplicates
    rows.add(message.toMap());
    await _writeList(_kPendingMsgs, rows);
  }

  @override
  Future<List<PendingChatMessage>> getPendingMessages({String? chatId}) async {
    final rows = await _readList(_kPendingMsgs);
    final list = rows
        .where((r) => chatId == null || r['chat_id'] == chatId)
        .map(PendingChatMessage.fromMap)
        .toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  @override
  Future<void> updatePendingMessage(PendingChatMessage message) async {
    final rows = await _readList(_kPendingMsgs);
    final idx = rows.indexWhere((r) => r['id'] == message.id);
    if (idx != -1) {
      rows[idx] = message.toMap();
      await _writeList(_kPendingMsgs, rows);
    }
  }

  @override
  Future<void> removePendingMessage(String messageId) async {
    final rows = await _readList(_kPendingMsgs);
    rows.removeWhere((r) => r['id'] == messageId);
    await _writeList(_kPendingMsgs, rows);
  }

  // ---------------------------------------------------------------------------
  // Summary & Metadata
  // ---------------------------------------------------------------------------

  @override
  Future<int> getPendingChangeCount(String? userId) async {
    final msgs = await _readList(_kPendingMsgs);
    var total = msgs.length;

    if (userId != null && userId.isNotEmpty) {
      final listings = await _readList(_kListings);
      total += listings
          .where((r) =>
              r['owner_id'] == userId &&
              (r['sync_status'] ?? ListingSyncStatus.synced) !=
                  ListingSyncStatus.synced)
          .length;

      final profiles = await _readList(_kProfiles);
      total += profiles
          .where((r) =>
              r['id'] == userId &&
              r['sync_status'] == ProfileSyncStatus.pendingUpdate)
          .length;
    }
    return total;
  }

  @override
  Future<String?> getMeta(String key) async {
    final prefs = await _store;
    final raw = prefs.getString(_kMeta);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return decoded[key]?.toString();
  }

  @override
  Future<void> setMeta(String key, String value) async {
    final prefs = await _store;
    final raw = prefs.getString(_kMeta);
    final map = <String, String>{};
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        decoded.forEach((k, v) => map[k.toString()] = v.toString());
      }
    }
    map[key] = value;
    await prefs.setString(_kMeta, jsonEncode(map));
  }
}
