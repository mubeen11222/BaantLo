import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/rental_models.dart';
import '../models/sync_models.dart';
import 'local_database.dart';

LocalDatabase createLocalDatabase() => SqfliteLocalDatabase();

/// Lightweight SQLite database powered by `sqflite` for Android/iOS/macOS.
///
/// Only stores essential text data in 4 tables:
/// - `listings`         (cached text fields + pending offline changes)
/// - `cached_profiles`  (non-sensitive user profile + sync status)
/// - `pending_messages` (unsent offline chat messages)
/// - `sync_meta`        (simple key/value metadata like `last_synced_at`)
class SqfliteLocalDatabase implements LocalDatabase {
  static const int _dbVersion = 2;
  static const String _dbName = 'baantlo_offline.db';

  Database? _db;
  final String? customPath;

  SqfliteLocalDatabase({this.customPath});

  Future<Database> get _database async {
    if (_db != null && _db!.isOpen) return _db!;
    await init();
    return _db!;
  }

  @override
  Future<void> init() async {
    if (_db != null && _db!.isOpen) return;

    final String dbPath;
    if (customPath != null) {
      dbPath = customPath!;
    } else {
      final dir = await getDatabasesPath();
      dbPath = p.join(dir, _dbName);
    }

    _db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await _createSchema(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Safe non-destructive migration from v1 to v2.
        await _createSchema(db);
        if (oldVersion < 2) {
          try {
            await db.execute(
              "ALTER TABLE cached_profiles ADD COLUMN sync_status TEXT NOT NULL DEFAULT 'synced'",
            );
          } catch (_) {
            // Column already exists.
          }
          // Drop unused heavy tables from earlier draft without touching user data.
          await db.execute('DROP TABLE IF EXISTS listing_images');
          await db.execute('DROP TABLE IF EXISTS sync_queue');
        }
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS listings (
        id TEXT PRIMARY KEY,
        remote_id TEXT,
        owner_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL,
        price INTEGER NOT NULL,
        price_unit TEXT NOT NULL DEFAULT 'day',
        location TEXT NOT NULL,
        condition TEXT NOT NULL DEFAULT 'Good',
        emoji TEXT NOT NULL DEFAULT '📦',
        distance REAL NOT NULL DEFAULT 0.8,
        rating REAL NOT NULL DEFAULT 4.8,
        owner_name TEXT NOT NULL DEFAULT 'BaantLo Member',
        owner_phone TEXT NOT NULL DEFAULT '',
        response_time TEXT NOT NULL DEFAULT '',
        image_urls TEXT NOT NULL DEFAULT '[]',
        is_available INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        map_x REAL NOT NULL DEFAULT 50.0,
        map_y REAL NOT NULL DEFAULT 50.0,
        latitude REAL,
        longitude REAL,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        local_updated_at TEXT NOT NULL,
        server_updated_at TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_profiles (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        sector TEXT NOT NULL DEFAULT 'F-9, Islamabad',
        avatar_url TEXT,
        rating REAL NOT NULL DEFAULT 5.0,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        created_at TEXT,
        cached_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS pending_messages (
        id TEXT PRIMARY KEY,
        chat_id TEXT NOT NULL,
        sender_id TEXT NOT NULL,
        content TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        retry_count INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_listings_available ON listings(is_available, is_deleted)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_listings_owner ON listings(owner_id, is_deleted)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_listings_sync ON listings(sync_status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_pending_messages_chat ON pending_messages(chat_id, created_at)',
    );
  }

  @override
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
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
    final db = await _database;
    final rows = await db.query(
      'listings',
      where: 'is_available = 1 AND is_deleted = 0',
      orderBy: 'created_at DESC',
      limit: limit,
      offset: limit != null ? offset : null,
    );
    return rows
        .map((r) => RentalItem.fromLocalMap(r, currentUserId: currentUserId))
        .toList();
  }

  @override
  Future<List<RentalItem>> getMyListings(String userId) async {
    final db = await _database;
    final rows = await db.query(
      'listings',
      where: 'owner_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows
        .map((r) => RentalItem.fromLocalMap(r, currentUserId: userId))
        .toList();
  }

  @override
  Future<RentalItem?> getListingById(String id, {String? currentUserId}) async {
    final db = await _database;
    final rows = await db.query(
      'listings',
      where: 'id = ? OR remote_id = ?',
      whereArgs: [id, id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return RentalItem.fromLocalMap(rows.first, currentUserId: currentUserId);
  }

  @override
  Future<List<RentalItem>> getPendingListings(String ownerId) async {
    final db = await _database;
    final rows = await db.query(
      'listings',
      where: "owner_id = ? AND sync_status != ?",
      whereArgs: [ownerId, ListingSyncStatus.synced],
      orderBy: 'local_updated_at ASC',
    );
    return rows
        .map((r) => RentalItem.fromLocalMap(r, currentUserId: ownerId))
        .toList();
  }

  @override
  Future<void> upsertListing(RentalItem item) async {
    final db = await _database;
    await db.insert(
      'listings',
      item.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> mergeServerListings(
    List<RentalItem> serverItems, {
    bool isOwnerSubset = false,
    String? ownerId,
  }) async {
    final db = await _database;
    await db.transaction((txn) async {
      for (final serverItem in serverItems) {
        final existing = await txn.query(
          'listings',
          columns: ['id', 'sync_status', 'is_deleted'],
          where: 'id = ? OR remote_id = ?',
          whereArgs: [serverItem.id, serverItem.id],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          final status = existing.first['sync_status']?.toString() ??
              ListingSyncStatus.synced;
          final isDeleted = existing.first['is_deleted'] == 1;
          // Never overwrite unsynced local changes.
          if (status != ListingSyncStatus.synced || isDeleted) continue;
        }
        await txn.insert(
          'listings',
          serverItem
              .copyWith(
                remoteId: serverItem.id,
                syncStatus: ListingSyncStatus.synced,
              )
              .toLocalMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // If this was the owner's full listing set, prune removed synced items.
      if (isOwnerSubset && ownerId != null) {
        final serverIds = serverItems.map((e) => e.id).toSet();
        final ownerRows = await txn.query(
          'listings',
          columns: ['id', 'sync_status'],
          where: 'owner_id = ?',
          whereArgs: [ownerId],
        );
        for (final row in ownerRows) {
          final id = row['id']?.toString() ?? '';
          final status = row['sync_status']?.toString() ?? ListingSyncStatus.synced;
          if (status == ListingSyncStatus.synced &&
              !id.startsWith('local_') &&
              !serverIds.contains(id)) {
            await txn.delete('listings', where: 'id = ?', whereArgs: [id]);
          }
        }
      }

      // Storage optimization: keep at most [maxCachedListings] synced public rows.
      await txn.rawDelete('''
        DELETE FROM listings
        WHERE sync_status = 'synced'
          AND is_deleted = 0
          AND id NOT IN (
            SELECT id FROM listings
            WHERE sync_status = 'synced' AND is_deleted = 0
            ORDER BY created_at DESC
            LIMIT ?
          )
      ''', [LocalDatabase.maxCachedListings]);
    });
  }

  @override
  Future<void> promoteLocalListingToRemote({
    required String localId,
    required RentalItem serverItem,
  }) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.insert(
        'listings',
        serverItem
            .copyWith(
              remoteId: serverItem.id,
              syncStatus: ListingSyncStatus.synced,
              localUpdatedAt: DateTime.now().toUtc(),
              serverUpdatedAt: serverItem.serverUpdatedAt ?? DateTime.now().toUtc(),
            )
            .toLocalMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (localId != serverItem.id) {
        await txn.delete('listings', where: 'id = ?', whereArgs: [localId]);
      }
    });
  }

  @override
  Future<void> deleteListingRow(String id) async {
    final db = await _database;
    await db.delete(
      'listings',
      where: 'id = ? OR remote_id = ?',
      whereArgs: [id, id],
    );
  }

  // ---------------------------------------------------------------------------
  // User Profile (non-sensitive fields only)
  // ---------------------------------------------------------------------------

  @override
  Future<void> saveProfile(
    UserProfile profile, {
    String syncStatus = ProfileSyncStatus.synced,
  }) async {
    final db = await _database;
    final map = profile.toLocalMap();
    map['sync_status'] = syncStatus;
    await db.insert(
      'cached_profiles',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<UserProfile?> getProfile(String userId) async {
    final db = await _database;
    final rows = await db.query(
      'cached_profiles',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  @override
  Future<String> getProfileSyncStatus(String userId) async {
    final db = await _database;
    final rows = await db.query(
      'cached_profiles',
      columns: ['sync_status'],
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return ProfileSyncStatus.synced;
    return rows.first['sync_status']?.toString() ?? ProfileSyncStatus.synced;
  }

  // ---------------------------------------------------------------------------
  // Offline Chat Pending Queue
  // ---------------------------------------------------------------------------

  @override
  Future<void> enqueueMessage(PendingChatMessage message) async {
    final db = await _database;
    await db.insert(
      'pending_messages',
      message.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore, // Prevent duplicate enqueue
    );
  }

  @override
  Future<List<PendingChatMessage>> getPendingMessages({String? chatId}) async {
    final db = await _database;
    final rows = await db.query(
      'pending_messages',
      where: chatId != null ? 'chat_id = ?' : null,
      whereArgs: chatId != null ? [chatId] : null,
      orderBy: 'created_at ASC',
    );
    return rows.map(PendingChatMessage.fromMap).toList();
  }

  @override
  Future<void> updatePendingMessage(PendingChatMessage message) async {
    final db = await _database;
    await db.update(
      'pending_messages',
      message.toMap(),
      where: 'id = ?',
      whereArgs: [message.id],
    );
  }

  @override
  Future<void> removePendingMessage(String messageId) async {
    final db = await _database;
    await db.delete(
      'pending_messages',
      where: 'id = ?',
      whereArgs: [messageId],
    );
  }

  // ---------------------------------------------------------------------------
  // Summary & Metadata
  // ---------------------------------------------------------------------------

  @override
  Future<int> getPendingChangeCount(String? userId) async {
    final db = await _database;
    var total = 0;

    final msgResult =
        await db.rawQuery('SELECT COUNT(*) AS cnt FROM pending_messages');
    total += Sqflite.firstIntValue(msgResult) ?? 0;

    if (userId != null && userId.isNotEmpty) {
      final listResult = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM listings WHERE owner_id = ? AND sync_status != ?',
        [userId, ListingSyncStatus.synced],
      );
      total += Sqflite.firstIntValue(listResult) ?? 0;

      final profResult = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM cached_profiles WHERE id = ? AND sync_status = ?',
        [userId, ProfileSyncStatus.pendingUpdate],
      );
      total += Sqflite.firstIntValue(profResult) ?? 0;
    }
    return total;
  }

  @override
  Future<String?> getMeta(String key) async {
    final db = await _database;
    final rows = await db.query(
      'sync_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value']?.toString();
  }

  @override
  Future<void> setMeta(String key, String value) async {
    final db = await _database;
    await db.insert(
      'sync_meta',
      {
        'key': key,
        'value': value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
