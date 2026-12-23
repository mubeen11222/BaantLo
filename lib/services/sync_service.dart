import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/rental_models.dart';
import '../models/sync_models.dart';
import 'auth_service.dart';
import 'chat_service.dart';
import 'connectivity_service.dart';
import 'listing_service.dart';
import 'local_database.dart';
import 'supabase_service.dart';

/// Simple, lightweight synchronization service for BaantLo.
///
/// Runs when internet returns (no background services or isolates) and syncs:
/// 1. Pending user profile edits
/// 2. Pending offline listings (create / update / delete) — text fields only
/// 3. Pending offline chat messages (FIFO, removed only after server confirms)
class SyncService {
  final LocalDatabase _db;
  final ListingService _listingService;
  final AuthService _authService;
  final ChatService _chatService;
  final ConnectivityService _connectivity;
  final String? Function() _currentUserIdProvider;

  bool _isSyncing = false;
  Future<SyncSummary>? _activeSync;

  SyncService({
    required LocalDatabase db,
    required ListingService listingService,
    required AuthService authService,
    required ChatService chatService,
    required ConnectivityService connectivity,
    String? Function()? currentUserIdProvider,
  })  : _db = db,
        _listingService = listingService,
        _authService = authService,
        _chatService = chatService,
        _connectivity = connectivity,
        _currentUserIdProvider =
            currentUserIdProvider ?? (() => SupabaseService.currentUserId);

  bool get isSyncing => _isSyncing;

  /// Runs a single serialized sync pass (prevents duplicate uploads if called twice).
  Future<SyncSummary> syncAll() {
    final inFlight = _activeSync;
    if (inFlight != null) return inFlight;

    final future = _runSync();
    _activeSync = future;
    future.whenComplete(() {
      if (_activeSync == future) _activeSync = null;
    });
    return future;
  }

  Future<SyncSummary> _runSync() async {
    _isSyncing = true;
    int synced = 0;
    int failed = 0;
    String? lastError;

    try {
      await _db.init();
      final online = await _connectivity.checkNow();
      if (!online) {
        return const SyncSummary(lastError: 'No internet connection');
      }

      final uid = _currentUserIdProvider();
      if (uid == null || uid.isEmpty) {
        return const SyncSummary();
      }

      // 1. Sync pending profile edit (if any)
      final profStatus = await _db.getProfileSyncStatus(uid);
      if (profStatus == ProfileSyncStatus.pendingUpdate) {
        final localProfile = await _db.getProfile(uid);
        if (localProfile != null) {
          try {
            final updated = await _authService.updateProfile(
              fullName: localProfile.fullName,
              phone: localProfile.phone,
              sector: localProfile.sector,
              avatarUrl: localProfile.avatarUrl,
            );
            await _db.saveProfile(updated, syncStatus: ProfileSyncStatus.synced);
            synced++;
          } catch (e) {
            failed++;
            lastError = SupabaseService.formatError(e);
          }
        }
      }

      // 2. Sync pending listings (text fields only, no offline image uploads)
      final pendingListings = await _db.getPendingListings(uid);
      for (final item in pendingListings) {
        try {
          await _syncListing(item);
          synced++;
        } catch (e) {
          failed++;
          lastError = SupabaseService.formatError(e);
        }
      }

      // 3. Sync pending offline chat messages (FIFO)
      final pendingMessages = await _db.getPendingMessages();
      for (final msg in pendingMessages) {
        try {
          await _chatService.sendMessage(
            chatId: msg.chatId,
            content: msg.content,
          );
          await _db.removePendingMessage(msg.id);
          synced++;
        } catch (e) {
          failed++;
          lastError = SupabaseService.formatError(e);
          await _db.updatePendingMessage(
            msg.copyWith(
              status: MessageSyncStatus.failed,
              retryCount: msg.retryCount + 1,
              lastError: lastError,
            ),
          );
        }
      }

      await _db.setMeta(
        'last_synced_at',
        DateTime.now().toUtc().toIso8601String(),
      );

      return SyncSummary(
        syncedCount: synced,
        failedCount: failed,
        lastError: lastError,
      );
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncListing(RentalItem item) async {
    switch (item.syncStatus) {
      case ListingSyncStatus.pendingCreate:
        // Idempotency guard: skip insert if already promoted to a server ID.
        if (item.remoteId != null && item.remoteId!.isNotEmpty) {
          await _db.upsertListing(
            item.copyWith(syncStatus: ListingSyncStatus.synced),
          );
          return;
        }
        final created = await _listingService.createListing(
          title: item.title,
          description: item.description,
          category: item.category,
          price: item.price,
          priceUnit: item.priceUnit,
          location: item.sector,
          // Keep only online URLs; never upload local paths.
          imageUrls: item.imageUrls
              .where((u) => u.startsWith('http://') || u.startsWith('https://'))
              .toList(),
          condition: item.condition,
          emoji: item.emoji,
          mapX: item.mapX,
          mapY: item.mapY,
          latitude: item.latitude,
          longitude: item.longitude,
        );
        await _db.promoteLocalListingToRemote(
          localId: item.id,
          serverItem: created,
        );
        break;

      case ListingSyncStatus.pendingUpdate:
        if (item.isLocalOnly) return;
        final updated = await _listingService.updateListing(
          itemId: item.effectiveServerId,
          title: item.title,
          description: item.description,
          category: item.category,
          price: item.price,
          location: item.sector,
          isAvailable: item.isAvailable,
          condition: item.condition,
          imageUrls: item.imageUrls
              .where((u) => u.startsWith('http://') || u.startsWith('https://'))
              .toList(),
          mapX: item.mapX,
          mapY: item.mapY,
          latitude: item.latitude,
          longitude: item.longitude,
        );
        await _db.upsertListing(
          updated.copyWith(
            remoteId: updated.id,
            syncStatus: ListingSyncStatus.synced,
            localUpdatedAt: DateTime.now().toUtc(),
          ),
        );
        break;

      case ListingSyncStatus.pendingDelete:
        if (item.isLocalOnly) {
          await _db.deleteListingRow(item.id);
          return;
        }
        try {
          await _listingService.deleteListing(item.effectiveServerId);
        } on PostgrestException catch (e) {
          final msg = e.message.toLowerCase();
          if (!msg.contains('not found') && e.code != 'PGRST116') rethrow;
        }
        await _db.deleteListingRow(item.id);
        break;

      default:
        break;
    }
  }
}
