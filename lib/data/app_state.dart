import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/rental_models.dart';
import '../models/sync_models.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../services/chat_service.dart';
import '../services/connectivity_service.dart';
import '../services/device_location_service.dart';
import '../services/geocoding_service.dart';
import '../services/listing_service.dart';
import '../services/local_database.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import '../services/sync_service.dart';
import '../widgets/location_picker.dart';
import 'listing_photos.dart';
import 'location_coordinates.dart';

enum AppScreen {
  home,
  category,
  detail,
  map,
  add,
  chat,
  chatThread,
  profile,
}

enum AppTab { home, map, add, chat, profile }

enum CategorySort { nearest, lowest, top }

enum ProfileTab { listings, rentals, requests }

class BaantLoState extends ChangeNotifier {
  static const List<RentalCategory> categories = [
    RentalCategory(id: 'cars', name: 'Cars & Bikes', emoji: '🚗'),
    RentalCategory(id: 'tools', name: 'Power Tools', emoji: '🛠️'),
    RentalCategory(id: 'devices', name: 'Devices & Cameras', emoji: '📷'),
    RentalCategory(id: 'audio', name: 'Speakers & Projectors', emoji: '📽️'),
    RentalCategory(id: 'camping', name: 'Camping & Sports', emoji: '⛺'),
    RentalCategory(id: 'ladders', name: 'Ladders & Home', emoji: '🪜'),
  ];

  final AuthService _authService = AuthService();
  final ListingService _listingService;
  final StorageService _storageService;
  final BookingService _bookingService = BookingService();
  final ChatService _chatService;
  final DeviceLocationService _deviceLocationService;
  final GeocodingService _geocodingService;
  final LocalDatabase _db;
  final ConnectivityService _connectivity;
  late final SyncService _syncService;
  static const _uuid = Uuid();

  int _threadGeneration = 0;
  String? threadError;

  StreamSubscription<AuthState>? _authSub;
  StreamSubscription<bool>? _onlineSub;
  StreamSubscription<void>? _restoredSub;
  Timer? _syncBannerTimer;
  RealtimeChannel? _activeChatChannel;
  final Map<String, Future<void>> _pendingReadUpdates = {};
  final Set<String> _sessionReadChatIds = {};
  final Map<String, int> _sessionReadMessageCounts = {};
  final Map<String, LatLng> _geocodedSectorCache = {};
  final Set<String> _geocodingInFlight = {};
  LatLng? _liveGpsPoint;
  String? _liveGpsLabel;
  bool isLocatingUser = false;

  bool isOnline = true;
  SyncUiStatus syncStatus = SyncUiStatus.online;
  int pendingSyncCount = 0;
  String? lastSyncError;
  bool _dbReady = false;
  bool hasMoreItems = true;
  bool isLoadingMoreItems = false;
  static const int pageSize = 20;

  List<RentalItem> _items = [];
  List<RentalItem> _myListings = [];
  List<BookingRecord> _myBookings = [];
  List<BookingRecord> _incomingRequests = [];
  List<ChatThread> _chats = [];
  UserProfile? _currentProfile;

  bool isLoadingItems = false;
  bool isLoadingChats = false;
  bool isLoadingProfile = false;
  String? itemsError;
  String? chatsError;
  String? listingsError;
  String? bookingsError;
  String? profileError;
  bool isLoadingListings = false;
  bool isLoadingBookings = false;
  int _itemsRequest = 0;
  int _listingsRequest = 0;
  int _bookingsRequest = 0;
  int _chatsRequest = 0;
  int _profileRequest = 0;

  AppScreen screen = AppScreen.home;
  AppTab activeTab = AppTab.home;
  String searchQuery = '';
  String selectedLocationFilter = TwinCitiesLocations.allFilterLabel;
  String selectedCategoryId = 'cars';
  CategorySort categorySort = CategorySort.nearest;
  String? selectedItemId;
  RentalItem? editingItem;
  int detailDays = 2;
  AppScreen previousScreen = AppScreen.home;
  String selectedMapPinId = '';
  String? activeChatId;
  ProfileTab profileTab = ProfileTab.listings;

  BaantLoState({
    ChatService? chatService,
    DeviceLocationService? deviceLocationService,
    GeocodingService? geocodingService,
    ListingService? listingService,
    StorageService? storageService,
    LocalDatabase? localDatabase,
    ConnectivityService? connectivityService,
    SyncService? syncService,
  })  : _chatService = chatService ?? ChatService(),
        _deviceLocationService =
            deviceLocationService ?? const DeviceLocationService(),
        _geocodingService = geocodingService ?? GeocodingService(),
        _listingService = listingService ?? ListingService(),
        _storageService = storageService ?? StorageService(),
        _db = localDatabase ?? LocalDatabase.instance,
        _connectivity = connectivityService ?? ConnectivityService() {
    _syncService = syncService ??
        SyncService(
          db: _db,
          listingService: _listingService,
          authService: _authService,
          chatService: _chatService,
          connectivity: _connectivity,
        );

    _authSub = _authService.authStateChanges.listen((state) {
      if (state.session != null) {
        refreshAll();
        unawaited(syncNow());
      } else {
        if (screen == AppScreen.add ||
            screen == AppScreen.chat ||
            screen == AppScreen.chatThread) {
          screen = AppScreen.home;
          activeTab = AppTab.home;
        }
        editingItem = null;
        if (state.event == AuthChangeEvent.signedOut) {
          _items = [];
          loadItems();
        }
        _currentProfile = null;
        _myListings = [];
        _myBookings = [];
        _incomingRequests = [];
        _chats = [];
        _unsubscribeActiveChat();
        notifyListeners();
      }
    });

    _onlineSub = _connectivity.onStatusChanged.listen((online) {
      isOnline = online;
      if (!online) {
        _syncBannerTimer?.cancel();
        syncStatus = SyncUiStatus.offline;
      } else if (syncStatus == SyncUiStatus.offline) {
        syncStatus = SyncUiStatus.online;
      }
      notifyListeners();
    });

    _restoredSub = _connectivity.onConnectionRestored.listen((_) {
      unawaited(syncNow());
    });

    unawaited(_initOfflineLayer());
    refreshAll();
  }

  Future<void> _initOfflineLayer() async {
    try {
      await _db.init();
      _dbReady = true;
      await _refreshPendingCount();
    } catch (_) {
      _dbReady = false;
    }
    try {
      await _connectivity.start();
      isOnline = _connectivity.isOnline;
      if (!isOnline) {
        syncStatus = SyncUiStatus.offline;
        notifyListeners();
      } else if (pendingSyncCount > 0 && isAuthenticated) {
        unawaited(syncNow());
      }
    } catch (_) {
      // Ignore connectivity plugin issues in headless widget tests.
    }
  }

  Future<void> _refreshPendingCount() async {
    if (!_dbReady) return;
    try {
      pendingSyncCount = await _db.getPendingChangeCount(currentUserId);
    } catch (_) {}
  }

  Future<SyncSummary> syncNow() async {
    if (!_dbReady) return const SyncSummary();

    _syncBannerTimer?.cancel();
    syncStatus = SyncUiStatus.syncing;
    lastSyncError = null;
    notifyListeners();

    final summary = await _syncService.syncAll();
    await _refreshPendingCount();

    final onlineNow = _connectivity.isOnline;
    isOnline = onlineNow;

    if (!onlineNow) {
      syncStatus = SyncUiStatus.offline;
      lastSyncError = summary.lastError;
    } else if (summary.hasErrors) {
      syncStatus = SyncUiStatus.failed;
      lastSyncError = summary.lastError;
    } else {
      lastSyncError = null;
      if (summary.syncedCount > 0) {
        syncStatus = SyncUiStatus.completed;
        _syncBannerTimer = Timer(const Duration(seconds: 3), () {
          if (syncStatus == SyncUiStatus.completed) {
            syncStatus = isOnline ? SyncUiStatus.online : SyncUiStatus.offline;
            notifyListeners();
          }
        });
      } else {
        syncStatus = SyncUiStatus.online;
      }
    }

    await _reloadListingsFromCache();
    // Refresh open chat thread if online and synced messages changed.
    final activeId = activeChatId;
    if (onlineNow && activeId != null && screen == AppScreen.chatThread) {
      await _refreshActiveThreadMessages(activeId);
    }
    notifyListeners();
    return summary;
  }

  Future<void> _reloadListingsFromCache() async {
    if (!_dbReady) return;
    try {
      final uid = currentUserId;
      _items = await _db.getAvailableListings(currentUserId: uid);
      if (uid != null) {
        _myListings = await _db.getMyListings(uid);
      }
      if (selectedMapItemOrNull == null) selectedMapPinId = '';
    } catch (_) {}
  }

  @override
  void dispose() {
    _itemsRequest++;
    _listingsRequest++;
    _bookingsRequest++;
    _chatsRequest++;
    _profileRequest++;
    _syncBannerTimer?.cancel();
    _authSub?.cancel();
    _onlineSub?.cancel();
    _restoredSub?.cancel();
    _connectivity.dispose();
    _unsubscribeActiveChat();
    _geocodingService.dispose();
    super.dispose();
  }

  bool get isAuthenticated => _authService.isAuthenticated;
  String? get currentUserId => SupabaseService.currentUserId;
  UserProfile? get currentProfile => _currentProfile;

  List<RentalItem> get items => List.unmodifiable(_items);
  List<RentalItem> get myListings => List.unmodifiable(_myListings);
  List<BookingRecord> get myBookings => List.unmodifiable(_myBookings);
  List<BookingRecord> get incomingRequests =>
      List.unmodifiable(_incomingRequests);
  List<ChatThread> get chats => List.unmodifiable(_chats);

  int get totalUnreadChats =>
      _chats.fold(0, (sum, chat) => sum + chat.unread);

  Future<void> refreshAll() async {
    await Future.wait([
      loadItems(),
      if (isAuthenticated) ...[
        loadProfile(),
        loadMyListings(),
        loadBookings(),
        loadChats(),
      ],
    ]);
  }

  Future<void> loadItems() async {
    final request = ++_itemsRequest;
    final uid = currentUserId;
    isLoadingItems = true;
    itemsError = null;
    notifyListeners();

    // 1. Cache-first: show SQLite listings immediately so the UI is usable offline.
    var loadedFromCache = false;
    try {
      await _db.init();
      _dbReady = true;
      final cached = await _db.getAvailableListings(currentUserId: uid);
      if (request == _itemsRequest && cached.isNotEmpty) {
        _items = cached;
        loadedFromCache = true;
        if (selectedMapItemOrNull == null) selectedMapPinId = '';
        notifyListeners();
      }
    } catch (_) {
      // Proceed to network if local DB is unavailable (e.g. headless widget test).
    }

    // 2. Refresh from Supabase when internet is available (first page only).
    try {
      final serverItems = await _listingService.fetchAvailableItems(
        limit: pageSize,
        offset: 0,
      );
      if (request != _itemsRequest) return;
      hasMoreItems = serverItems.length >= pageSize;
      if (_dbReady) {
        await _db.mergeServerListings(serverItems, ownerId: uid);
        _items = await _db.getAvailableListings(
          currentUserId: uid,
          limit: pageSize,
        );
      } else {
        _items = serverItems;
      }
      for (final item in _items) {
        if (item.latitude == null || item.longitude == null) {
          _ensureSectorGeocoded(item.sector);
        }
      }
      isOnline = true;
      if (syncStatus == SyncUiStatus.offline) {
        syncStatus = SyncUiStatus.online;
      }
      if (selectedMapItemOrNull == null) selectedMapPinId = '';
    } catch (e) {
      if (request == _itemsRequest) {
        if (loadedFromCache || _items.isNotEmpty) {
          // Keep cached listings visible cleanly instead of showing a blocking error.
          itemsError = null;
          isOnline = false;
          syncStatus = SyncUiStatus.offline;
        } else {
          itemsError = SupabaseService.formatError(e);
        }
      }
    } finally {
      if (request == _itemsRequest) {
        isLoadingItems = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreItems() async {
    if (isLoadingMoreItems || isLoadingItems || !hasMoreItems || !isOnline) {
      return;
    }
    final uid = currentUserId;
    isLoadingMoreItems = true;
    notifyListeners();
    try {
      final nextPage = await _listingService.fetchAvailableItems(
        limit: pageSize,
        offset: _items.length,
      );
      hasMoreItems = nextPage.length >= pageSize;
      if (_dbReady) {
        await _db.mergeServerListings(nextPage, ownerId: uid);
        _items = await _db.getAvailableListings(
          currentUserId: uid,
          limit: _items.length + nextPage.length,
        );
      } else {
        final existingIds = _items.map((e) => e.id).toSet();
        _items = [
          ..._items,
          ...nextPage.where((e) => !existingIds.contains(e.id)),
        ];
      }
    } catch (_) {
      // Keep already-loaded listings intact if pagination fails.
    } finally {
      isLoadingMoreItems = false;
      notifyListeners();
    }
  }

  Future<void> loadProfile() async {
    final uid = currentUserId;
    if (uid == null) return;
    final request = ++_profileRequest;
    bool current() => request == _profileRequest && uid == currentUserId;
    isLoadingProfile = true;
    profileError = null;
    notifyListeners();

    // Cache-first profile display (always init DB so cold-start offline never races).
    var hasPendingProfileEdit = false;
    var loadedFromCache = false;
    try {
      await _db.init();
      _dbReady = true;
      final cached = await _db.getProfile(uid);
      hasPendingProfileEdit =
          (await _db.getProfileSyncStatus(uid)) == ProfileSyncStatus.pendingUpdate;
      if (current() && cached != null) {
        _currentProfile = cached;
        loadedFromCache = true;
        isLoadingProfile = false;
        notifyListeners();
      }
    } catch (_) {}

    // Preserve local offline profile edits until they are synced, and never
    // hang waiting on the network when we already know we're offline.
    if (hasPendingProfileEdit || (!isOnline && loadedFromCache)) {
      if (current()) {
        isLoadingProfile = false;
        notifyListeners();
      }
      return;
    }

    try {
      final result = await _authService.fetchCurrentProfile();
      if (current()) {
        _currentProfile = result;
        _ensureSectorGeocoded(result?.sector);
        if (result != null && _dbReady) {
          await _db.saveProfile(result, syncStatus: ProfileSyncStatus.synced);
        }
      }
    } catch (e) {
      if (current() && _currentProfile == null) {
        profileError = SupabaseService.formatError(e);
      }
    } finally {
      if (current()) {
        isLoadingProfile = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMyListings() async {
    final uid = currentUserId;
    if (uid == null) return;
    final request = ++_listingsRequest;
    bool current() => request == _listingsRequest && uid == currentUserId;
    isLoadingListings = true;
    listingsError = null;
    notifyListeners();

    // Cache-first: immediately show locally saved + pending offline listings.
    var loadedFromCache = false;
    try {
      await _db.init();
      _dbReady = true;
      final cached = await _db.getMyListings(uid);
      if (current() && cached.isNotEmpty) {
        _myListings = cached;
        loadedFromCache = true;
        notifyListeners();
      }
    } catch (_) {}

    try {
      final result = await _listingService.fetchMyListings(uid);
      if (current()) {
        if (_dbReady) {
          await _db.mergeServerListings(
            result,
            isOwnerSubset: true,
            ownerId: uid,
          );
          _myListings = await _db.getMyListings(uid);
        } else {
          _myListings = result;
        }
      }
    } catch (e) {
      if (current()) {
        if (loadedFromCache || _myListings.isNotEmpty) {
          listingsError = null;
        } else {
          listingsError = SupabaseService.formatError(e);
        }
      }
    } finally {
      if (current()) {
        isLoadingListings = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadBookings() async {
    final uid = currentUserId;
    if (uid == null) return;
    final request = ++_bookingsRequest;
    bool current() => request == _bookingsRequest && uid == currentUserId;
    isLoadingBookings = true;
    bookingsError = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _bookingService.fetchMyBookings(),
        _bookingService.fetchIncomingRequests(),
      ]);
      if (!current()) return;
      _myBookings = results[0];
      _incomingRequests = results[1];
    } catch (e) {
      if (current()) bookingsError = SupabaseService.formatError(e);
    } finally {
      if (current()) {
        isLoadingBookings = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadChats() async {
    final uid = currentUserId;
    if (uid == null) return;
    final request = ++_chatsRequest;
    bool current() => request == _chatsRequest && uid == currentUserId;
    isLoadingChats = true;
    chatsError = null;
    notifyListeners();

    // Cache-first: show previously fetched conversation metadata offline.
    var loadedFromCache = false;
    try {
      await _db.init();
      _dbReady = true;
      final raw = await _db.getMeta('cached_chats_$uid');
      if (current() && raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          final cachedThreads = decoded.whereType<Map>().map((m) {
            final map = Map<String, dynamic>.from(m);
            final id = map['id']?.toString() ?? '';
            final existing = _chats.where((c) => c.id == id).firstOrNull;
            return ChatThread(
              id: id,
              itemId: (map['item_id'] ?? '').toString(),
              itemTitle: (map['item_title'] ?? 'Rental Item').toString(),
              itemCategory: (map['item_category'] ?? '').toString(),
              itemPrice: (map['item_price'] as num?)?.round() ?? 0,
              itemPriceUnit: (map['item_price_unit'] ?? 'day').toString(),
              itemLocation: (map['item_location'] ?? '').toString(),
              itemEmoji: (map['item_emoji'] ?? '📦').toString(),
              itemImageUrls: const [],
              renterId: (map['renter_id'] ?? '').toString(),
              ownerId: (map['owner_id'] ?? '').toString(),
              contactId: (map['contact_id'] ?? '').toString(),
              contactName: (map['contact_name'] ?? 'BaantLo User').toString(),
              contactAvatarUrl: map['contact_avatar_url']?.toString(),
              contactSector: (map['contact_sector'] ?? '').toString(),
              contactRating: (map['contact_rating'] as num?)?.toDouble() ?? 5.0,
              whatsapp: (map['whatsapp'] ?? '').toString(),
              unread: (map['unread'] as num?)?.toInt() ?? 0,
              time: (map['time'] ?? '').toString(),
              lastMessage: (map['last_message'] ?? '').toString(),
              messages: existing != null ? List.of(existing.messages) : [],
            );
          }).toList();
          if (cachedThreads.isNotEmpty) {
            _chats = cachedThreads;
            loadedFromCache = true;
            isLoadingChats = false;
            notifyListeners();
          }
        }
      }
    } catch (_) {}

    if (!isOnline && loadedFromCache) {
      if (current()) {
        isLoadingChats = false;
        notifyListeners();
      }
      return;
    }

    try {
      // Wait for any in-flight markChatAsRead updates so unread counts don't
      // race and reappear when navigating back to the Messages list.
      if (_pendingReadUpdates.isNotEmpty) {
        await Future.wait(
          _pendingReadUpdates.values.map((f) => f.catchError((_) {})),
        );
      }
      final fetched = await _chatService.fetchMyChats();
      if (!current()) return;
      for (final thread in fetched) {
        final existing = _chats.where((c) => c.id == thread.id).firstOrNull;
        if (existing != null) thread.messages.addAll(existing.messages);
        if (_sessionReadChatIds.contains(thread.id) &&
            thread.unread <= (_sessionReadMessageCounts[thread.id] ?? 0)) {
          thread.unread = 0;
        }
      }
      _chats = fetched;
      if (_dbReady) {
        final serialized = jsonEncode(
          fetched
              .map((t) => {
                    'id': t.id,
                    'item_id': t.itemId,
                    'item_title': t.itemTitle,
                    'item_category': t.itemCategory,
                    'item_price': t.itemPrice,
                    'item_price_unit': t.itemPriceUnit,
                    'item_location': t.itemLocation,
                    'item_emoji': t.itemEmoji,
                    'renter_id': t.renterId,
                    'owner_id': t.ownerId,
                    'contact_id': t.contactId,
                    'contact_name': t.contactName,
                    'contact_avatar_url': t.contactAvatarUrl,
                    'contact_sector': t.contactSector,
                    'contact_rating': t.contactRating,
                    'whatsapp': t.whatsapp,
                    'unread': t.unread,
                    'time': t.time,
                    'last_message': t.lastMessage,
                  })
              .toList(),
        );
        await _db.setMeta('cached_chats_$uid', serialized);
      }
    } catch (e) {
      if (current()) {
        if (loadedFromCache) {
          chatsError = null;
        } else {
          chatsError = SupabaseService.formatError(e);
        }
      }
    } finally {
      if (current()) {
        isLoadingChats = false;
        notifyListeners();
      }
    }
  }

  Future<void> signOut() async {
    _sessionReadChatIds.clear();
    _sessionReadMessageCounts.clear();
    _pendingReadUpdates.clear();
    await _authService.signOut();
    navigateTab(AppTab.home);
  }

  Future<UserProfile?> fetchPublicProfile(String userId) {
    return _authService.fetchPublicProfile(userId);
  }

  List<RentalItem> activeListingsForOwner(String ownerId) {
    final trimmed = ownerId.trim();
    if (trimmed.isEmpty) return const [];
    return _items.where((i) => i.ownerId == trimmed && i.isAvailable).toList();
  }

  Future<void> updateProfile({
    required String fullName,
    required String phone,
    String? sector,
    XFile? avatarFile,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      throw const AuthException('You must be logged in to update your profile.');
    }

    final resolvedSector = (sector != null && sector.trim().isNotEmpty)
        ? sector.trim()
        : (_currentProfile?.sector ?? 'F-9, Islamabad');
    final optimisticAvatar =
        clearAvatar ? null : (avatarUrl ?? _currentProfile?.avatarUrl);

    final online = _connectivity.isOnline;
    if (!online) {
      // Offline: save non-sensitive text fields locally and queue for sync.
      if (avatarFile != null) {
        throw Exception('Uploading a new profile photo requires an internet connection.');
      }
      final updatedLocal = UserProfile(
        id: uid,
        fullName: fullName.trim(),
        email: _currentProfile?.email ?? '',
        phone: phone.trim(),
        sector: resolvedSector,
        avatarUrl: optimisticAvatar,
        rating: _currentProfile?.rating ?? 5.0,
        createdAt: _currentProfile?.createdAt,
      );
      _currentProfile = updatedLocal;
      if (_dbReady) {
        await _db.saveProfile(
          updatedLocal,
          syncStatus: ProfileSyncStatus.pendingUpdate,
        );
        await _refreshPendingCount();
      }
      syncStatus = SyncUiStatus.offline;
      notifyListeners();
      return;
    }

    String? resolvedAvatarUrl = avatarUrl;
    if (avatarFile != null) {
      resolvedAvatarUrl = await _storageService.uploadAvatarImage(avatarFile);
    }
    try {
      final updated = await _authService.updateProfile(
        fullName: fullName,
        phone: phone,
        sector: sector,
        avatarUrl: resolvedAvatarUrl,
        clearAvatar: clearAvatar,
      );
      _currentProfile = updated;
      _ensureSectorGeocoded(updated.sector);
      if (_dbReady) {
        await _db.saveProfile(updated, syncStatus: ProfileSyncStatus.synced);
        await _refreshPendingCount();
      }
      notifyListeners();
    } catch (e) {
      // Network error during text edit: save locally as pending update.
      if (avatarFile != null) rethrow;
      final fallbackLocal = UserProfile(
        id: uid,
        fullName: fullName.trim(),
        email: _currentProfile?.email ?? '',
        phone: phone.trim(),
        sector: resolvedSector,
        avatarUrl: optimisticAvatar,
        rating: _currentProfile?.rating ?? 5.0,
        createdAt: _currentProfile?.createdAt,
      );
      _currentProfile = fallbackLocal;
      if (_dbReady) {
        await _db.saveProfile(
          fallbackLocal,
          syncStatus: ProfileSyncStatus.pendingUpdate,
        );
        await _refreshPendingCount();
      }
      isOnline = false;
      syncStatus = SyncUiStatus.offline;
      notifyListeners();
    }
  }

  RentalCategory getCategoryMeta(String catId) {
    return categories.firstWhere(
      (c) => c.id == catId,
      orElse: () => categories.first,
    );
  }

  LatLng? _lookupCachedOrLocalSector(String? rawSector) {
    final trimmed = rawSector?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final local = LocationCoordinates.lookupSector(trimmed);
    if (local != null) return local;
    return _geocodedSectorCache[trimmed.toLowerCase()];
  }

  void _ensureSectorGeocoded(String? rawSector) {
    final trimmed = rawSector?.trim() ?? '';
    if (trimmed.isEmpty ||
        trimmed == TwinCitiesLocations.allFilterLabel ||
        LocationCoordinates.lookupSector(trimmed) != null) {
      return;
    }
    final key = trimmed.toLowerCase();
    if (_geocodedSectorCache.containsKey(key) ||
        _geocodingInFlight.contains(key)) {
      return;
    }
    _geocodingInFlight.add(key);
    unawaited(() async {
      try {
        final places = await _geocodingService.searchPlaces(trimmed, limit: 1);
        if (places.isNotEmpty) {
          _geocodedSectorCache[key] = places.first.point;
          notifyListeners();
        }
      } catch (_) {
        // Ignore network errors; fallback coordinates remain usable.
      } finally {
        _geocodingInFlight.remove(key);
      }
    }());
  }

  bool get isUsingLiveGps => _liveGpsPoint != null;

  LatLng? get userLocationPoint {
    if (_liveGpsPoint != null) return _liveGpsPoint;

    if (selectedLocationFilter != TwinCitiesLocations.allFilterLabel) {
      final filterPoint = _lookupCachedOrLocalSector(selectedLocationFilter);
      if (filterPoint != null) return filterPoint;
    }

    if (isAuthenticated) {
      final profilePoint = _lookupCachedOrLocalSector(_currentProfile?.sector);
      if (profilePoint != null) return profilePoint;
    }

    return null;
  }

  String get activeLocationLabel {
    if (_liveGpsPoint != null) {
      return _liveGpsLabel ?? 'Live GPS';
    }
    if (selectedLocationFilter != TwinCitiesLocations.allFilterLabel) {
      return selectedLocationFilter;
    }
    final profileSector = _currentProfile?.sector.trim() ?? '';
    if (isAuthenticated && profileSector.isNotEmpty) {
      return profileSector;
    }
    return 'Islamabad & RWP';
  }

  Future<DeviceLocationResult> detectCurrentLocation() async {
    if (isLocatingUser) {
      return DeviceLocationResult(point: _liveGpsPoint);
    }
    isLocatingUser = true;
    notifyListeners();
    try {
      final result = await _deviceLocationService.getCurrentPosition();
      final pt = result.point;
      if (pt != null) {
        _liveGpsPoint = pt;
        _liveGpsLabel = LocationCoordinates.nearestAreaName(pt);
        notifyListeners();
        unawaited(() async {
          try {
            final label = await _geocodingService.reverseGeocode(pt);
            if (_liveGpsPoint == pt && label.trim().isNotEmpty) {
              _liveGpsLabel = label;
              notifyListeners();
            }
          } catch (_) {}
        }());
      }
      return result;
    } finally {
      isLocatingUser = false;
      notifyListeners();
    }
  }

  LatLng get referenceCenter =>
      userLocationPoint ?? LocationCoordinates.defaultCenter;

  LatLng itemPoint(RentalItem item) {
    if (item.latitude != null &&
        item.longitude != null &&
        item.latitude!.isFinite &&
        item.longitude!.isFinite &&
        (item.latitude!.abs() > 0.01 || item.longitude!.abs() > 0.01)) {
      return LatLng(item.latitude!, item.longitude!);
    }

    if (LocationCoordinates.lookupSector(item.sector) != null) {
      return LocationCoordinates.resolveForItem(
        sector: item.sector,
        seed: item.id,
      );
    }

    final cached = _geocodedSectorCache[item.sector.trim().toLowerCase()];
    if (cached != null) return cached;

    _ensureSectorGeocoded(item.sector);
    return LocationCoordinates.resolveForItem(
      sector: item.sector,
      seed: item.id,
    );
  }

  double distanceKm(RentalItem item) =>
      LocationCoordinates.distanceKm(referenceCenter, itemPoint(item));

  Iterable<RentalItem> get itemsInLocation {
    final filter = selectedLocationFilter;
    if (filter == TwinCitiesLocations.allFilterLabel) return _items;
    final area = filter.split(',').first.trim().toLowerCase();
    return _items.where((item) =>
      item.sector.split(',').first.trim().toLowerCase() == area ||
      item.sector.toLowerCase().contains(filter.toLowerCase()));
  }

  int countItemsInCategory(String catId) =>
      itemsInLocation.where((item) => item.category == catId).length;

  List<RentalItem> get filteredHomeItems {
    final q = searchQuery.trim().toLowerCase();
    final matches = itemsInLocation.where((item) {
      if (q.isEmpty) return true;
      final catName = getCategoryMeta(item.category).name.toLowerCase();
      return item.title.toLowerCase().contains(q) ||
          item.sector.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          catName.contains(q);
    }).toList();
    switch (categorySort) {
      case CategorySort.nearest:
        matches.sort((a,b) => distanceKm(a).compareTo(distanceKm(b)));
      case CategorySort.lowest:
        matches.sort((a,b) => a.price.compareTo(b.price));
      case CategorySort.top:
        matches.sort((a,b) => b.rating.compareTo(a.rating));
    }
    return matches;
  }

  List<RentalItem> get sortedCategoryItems => filteredHomeItems
      .where((item) => item.category == selectedCategoryId).toList();

  RentalItem? get selectedItemOrNull {
    if (_items.isEmpty && _myListings.isEmpty) return null;
    for (final i in _items) {
      if (i.id == selectedItemId) return i;
    }
    for (final i in _myListings) {
      if (i.id == selectedItemId) return i;
    }
    return null;
  }

  RentalItem? get selectedMapItemOrNull {
    if (_items.isEmpty) return null;
    for (final i in _items) {
      if (i.id == selectedMapPinId) return i;
    }
    return null;
  }

  ChatThread? get activeChatOrNull {
    if (_chats.isEmpty) return null;
    for (final c in _chats) {
      if (c.id == activeChatId) return c;
    }
    return null;
  }

  void navigateTab(AppTab tab) {
    _unsubscribeActiveChat();
    if (tab != AppTab.add) {
      editingItem = null;
    }
    activeTab = tab;
    switch (tab) {
      case AppTab.home:
        screen = AppScreen.home;
      case AppTab.map:
        screen = AppScreen.map;
      case AppTab.add:
        screen = AppScreen.add;
      case AppTab.chat:
        screen = AppScreen.chat;
        loadChats();
      case AppTab.profile:
        screen = AppScreen.profile;
        loadProfile();
        loadMyListings();
        loadBookings();
    }
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void setLocationFilter(String location) {
    selectedLocationFilter = location;
    _ensureSectorGeocoded(location);
    notifyListeners();
  }

  void openCategory(String catId) {
    selectedCategoryId = catId;
    screen = AppScreen.category;
    notifyListeners();
  }

  void setCategorySort(CategorySort sort) {
    categorySort = sort;
    notifyListeners();
  }

  void openItemDetail(String itemId, {AppScreen? fromScreen}) {
    previousScreen = fromScreen ?? screen;
    selectedItemId = itemId;
    detailDays = 2;
    screen = AppScreen.detail;
    notifyListeners();
  }

  void startEditListing(RentalItem item) {
    editingItem = item;
    activeTab = AppTab.add;
    screen = AppScreen.add;
    notifyListeners();
  }

  void changeDetailDays(int delta) {
    detailDays = (detailDays + delta).clamp(1, 14);
    notifyListeners();
  }

  void selectMapPin(String itemId) {
    selectedMapPinId = itemId;
    notifyListeners();
  }

  void setProfileTab(ProfileTab tab) {
    profileTab = tab;
    notifyListeners();
  }

  void goBack() {
    if (screen == AppScreen.category) {
      screen = AppScreen.home;
      activeTab = AppTab.home;
    } else if (screen == AppScreen.detail) {
      screen = previousScreen;
      if (previousScreen == AppScreen.home) activeTab = AppTab.home;
      if (previousScreen == AppScreen.map) activeTab = AppTab.map;
      if (previousScreen == AppScreen.profile) activeTab = AppTab.profile;
      if (previousScreen == AppScreen.chatThread) activeTab = AppTab.chat;
    } else if (screen == AppScreen.chatThread) {
      _unsubscribeActiveChat();
      screen = AppScreen.chat;
      activeTab = AppTab.chat;
      loadChats();
    } else {
      screen = AppScreen.home;
      activeTab = AppTab.home;
    }
    notifyListeners();
  }

  /// Saves a listing lightweight offline-first (text fields only — NO offline
  /// image caching). When online, images upload normally to Supabase Storage.
  /// When offline, text fields are saved to SQLite as pending and synced later.
  ///
  /// Returns `true` if saved offline/pending sync, `false` if synced live.
  Future<bool> saveListing({
    String? existingItemId,
    required String title,
    required String category,
    required int price,
    required String sector,
    required String description,
    String condition = 'Like New',
    required List<XFile> newImages,
    List<String> existingImageUrls = const [],
    bool isAvailable = true,
    double? latitude,
    double? longitude,
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      throw const AuthException('Please sign in to publish a listing.');
    }

    final catMeta = getCategoryMeta(category);
    final resolvedSector =
        sector.trim().isEmpty ? 'F-9, Islamabad' : sector.trim();
    final point = LocationCoordinates.resolveForItem(
      latitude: latitude,
      longitude: longitude,
      sector: resolvedSector,
      applySpread: false,
    );
    final legacy = LocationCoordinates.toLegacyPercent(point);
    final resolvedDesc = description.trim().isEmpty
        ? 'Available for local pickup in $resolvedSector.'
        : description.trim();

    if (!_dbReady) {
      try {
        await _db.init();
        _dbReady = true;
      } catch (_) {
        _dbReady = false;
      }
    }

    if (!_dbReady) {
      // No local DB available: perform normal online Supabase request directly.
      List<String> onlineUrls = ownerPhotos(existingImageUrls)
          .where((u) => u.startsWith('http://') || u.startsWith('https://'))
          .toList();
      if (newImages.isNotEmpty) {
        final uploaded = await _storageService.uploadListingImages(newImages);
        onlineUrls = [...onlineUrls, ...uploaded];
      }
      if (existingItemId != null) {
        await _listingService.updateListing(
          itemId: existingItemId,
          title: title,
          description: resolvedDesc,
          category: category,
          price: price,
          location: resolvedSector,
          isAvailable: isAvailable,
          condition: condition,
          imageUrls: onlineUrls,
          mapX: legacy.mapX,
          mapY: legacy.mapY,
          latitude: point.latitude,
          longitude: point.longitude,
        );
        editingItem = null;
      } else {
        await _listingService.createListing(
          title: title,
          description: resolvedDesc,
          category: category,
          price: price,
          location: resolvedSector,
          imageUrls: onlineUrls,
          condition: condition,
          emoji: catMeta.emoji,
          mapX: legacy.mapX,
          mapY: legacy.mapY,
          latitude: point.latitude,
          longitude: point.longitude,
        );
      }
      await Future.wait([loadItems(), loadMyListings()]);
      activeTab = AppTab.home;
      screen = AppScreen.home;
      notifyListeners();
      return false;
    }

    final online = await _connectivity.checkNow().catchError((_) => false);
    isOnline = online;

    // Upload images only when online (never cache image bytes locally).
    List<String> onlineUrls = ownerPhotos(existingImageUrls)
        .where((u) => u.startsWith('http://') || u.startsWith('https://'))
        .toList();
    if (online && newImages.isNotEmpty) {
      final uploaded = await _storageService.uploadListingImages(newImages);
      onlineUrls = [...onlineUrls, ...uploaded];
    }

    final now = DateTime.now().toUtc();
    final isEditing = existingItemId != null;
    final listingId = existingItemId ?? 'local_${_uuid.v4()}';
    final existingLocal = isEditing
        ? await _db.getListingById(existingItemId, currentUserId: uid)
        : null;

    final nextSyncStatus = (existingLocal != null && existingLocal.isLocalOnly)
        ? ListingSyncStatus.pendingCreate
        : (isEditing
            ? ListingSyncStatus.pendingUpdate
            : ListingSyncStatus.pendingCreate);

    final localItem = RentalItem(
      id: listingId,
      remoteId: existingLocal?.remoteId,
      ownerId: uid,
      title: title.trim(),
      category: category,
      price: price,
      priceUnit: existingLocal?.priceUnit ?? 'day',
      distance: existingLocal?.distance ?? 0.5,
      sector: resolvedSector,
      rating: existingLocal?.rating ?? 5.0,
      owner: existingLocal?.owner ??
          _currentProfile?.fullName ??
          'BaantLo Member',
      whatsapp: existingLocal?.whatsapp ?? _currentProfile?.phone ?? '',
      responseTime: existingLocal?.responseTime ?? '',
      condition: condition,
      description: resolvedDesc,
      emoji: existingLocal?.emoji ?? catMeta.emoji,
      imageUrls: onlineUrls,
      isAvailable: isEditing ? isAvailable : true,
      isDeleted: false,
      mapX: legacy.mapX,
      mapY: legacy.mapY,
      latitude: point.latitude,
      longitude: point.longitude,
      isMine: true,
      syncStatus: nextSyncStatus,
      localUpdatedAt: now,
      serverUpdatedAt: existingLocal?.serverUpdatedAt,
      createdAt: existingLocal?.createdAt ?? now,
    );

    await _db.upsertListing(localItem);
    if (isEditing) editingItem = null;
    await _reloadListingsFromCache();
    await _refreshPendingCount();
    activeTab = AppTab.home;
    screen = AppScreen.home;
    notifyListeners();

    if (!online) {
      syncStatus = SyncUiStatus.offline;
      notifyListeners();
      return true;
    }

    final summary = await syncNow();
    return summary.hasErrors || !isOnline || pendingSyncCount > 0;
  }

  Future<String> deleteListing(String itemId) async {
    if (!_dbReady) {
      final result = await _listingService.deleteListing(itemId);
      await Future.wait([loadItems(), loadMyListings()]);
      if (screen == AppScreen.detail && selectedItemId == itemId) {
        goBack();
      }
      return result;
    }

    final uid = currentUserId;
    final local = await _db.getListingById(itemId, currentUserId: uid);
    if (local != null && local.isLocalOnly) {
      await _db.deleteListingRow(local.id);
      await _reloadListingsFromCache();
      await _refreshPendingCount();
      if (screen == AppScreen.detail && selectedItemId == itemId) {
        goBack();
      }
      notifyListeners();
      return 'deleted_offline';
    }

    if (local != null) {
      await _db.upsertListing(
        local.copyWith(
          isDeleted: true,
          isAvailable: false,
          syncStatus: ListingSyncStatus.pendingDelete,
          localUpdatedAt: DateTime.now().toUtc(),
        ),
      );
    }

    await _reloadListingsFromCache();
    await _refreshPendingCount();
    if (screen == AppScreen.detail && selectedItemId == itemId) {
      goBack();
    }
    notifyListeners();

    final online = await _connectivity.checkNow().catchError((_) => false);
    if (!online) {
      isOnline = false;
      syncStatus = SyncUiStatus.offline;
      notifyListeners();
      return 'queued_offline';
    }

    final summary = await syncNow();
    return summary.hasErrors ? 'queued_offline' : 'deleted';
  }

  Future<BookingRecord> createBooking({
    required RentalItem item,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final record = await _bookingService.createBooking(
      item: item,
      startDate: startDate,
      endDate: endDate,
    );
    await loadBookings();
    return record;
  }

  BookingRecord? activeAcceptedBookingForItem(String itemId) {
    for (final b in _incomingRequests) {
      if (b.itemId == itemId && b.status == 'accepted') {
        return b;
      }
    }
    return null;
  }

  Future<void> updateBookingStatus({
    required String bookingId,
    required String status,
  }) async {
    final updated = await _bookingService.updateBookingStatus(
      bookingId: bookingId,
      status: status,
    );

    final uid = currentUserId;
    if (uid != null && updated.ownerId == uid) {
      if (status == 'accepted') {
        try {
          await _listingService.setItemAvailability(
            itemId: updated.itemId,
            isAvailable: false,
          );
        } catch (_) {}
      } else if (status == 'completed') {
        final hasOtherAccepted = _incomingRequests.any(
          (b) =>
              b.id != updated.id &&
              b.itemId == updated.itemId &&
              b.status == 'accepted',
        );
        if (!hasOtherAccepted) {
          try {
            await _listingService.setItemAvailability(
              itemId: updated.itemId,
              isAvailable: true,
            );
          } catch (_) {}
        }
      }
    }

    await Future.wait([
      loadBookings(),
      loadItems(),
      loadMyListings(),
    ]);
  }

  Future<void> startChatWithItem(RentalItem item) async {
    final generation = _threadGeneration;
    final thread = await _chatService.getOrCreateChat(item: item);
    if (generation != _threadGeneration || screen != AppScreen.detail ||
        selectedItemId != item.id || !isAuthenticated) {
      return;
    }
    final idx = _chats.indexWhere((c) => c.id == thread.id);
    if (idx == -1) {
      _chats.insert(0, thread);
    } else {
      _chats[idx] = thread;
    }
    await openChatThread(thread.id);
  }

  Future<void> openChatThread(String chatId) async {
    _unsubscribeActiveChat();
    activeChatId = chatId;
    activeTab = AppTab.chat;
    screen = AppScreen.chatThread;
    notifyListeners();

    final generation = _threadGeneration;
    bool visible() => generation == _threadGeneration &&
        screen == AppScreen.chatThread && activeChatId == chatId &&
        activeChatOrNull != null && isAuthenticated;

    Future<void> markRead() async {
      if (!visible()) return;
      final thread = activeChatOrNull!;
      final incomingCount = thread.messages.where((m) => !m.isMe).length;
      final priorUnread = thread.unread;
      final readCount = incomingCount > priorUnread ? incomingCount : priorUnread;
      // Clear unread immediately once messages are visible to the user
      thread.unread = 0;
      _sessionReadChatIds.add(chatId);
      _sessionReadMessageCounts[chatId] = readCount;
      notifyListeners();

      final updateFuture = _chatService.markChatAsRead(chatId);
      _pendingReadUpdates[chatId] = updateFuture;
      try {
        await updateFuture;
      } catch (e) {
        if (visible()) {
          threadError = SupabaseService.formatError(e);
          notifyListeners();
        }
      } finally {
        if (_pendingReadUpdates[chatId] == updateFuture) {
          _pendingReadUpdates.remove(chatId);
        }
      }
    }

    Future<void> cacheThreadMessages(String id, List<ChatMessage> msgs) async {
      if (!_dbReady) return;
      try {
        final recent = msgs.length > 50 ? msgs.sublist(msgs.length - 50) : msgs;
        final payload = jsonEncode(
          recent
              .where((m) => !m.isPending && !m.isFailed)
              .map((m) => {
                    'id': m.id,
                    'sender_id': m.senderId,
                    'is_me': m.isMe,
                    'text': m.text,
                    'time': m.time,
                    'is_read': m.isRead,
                  })
              .toList(),
        );
        await _db.setMeta('cached_msgs_$id', payload);
      } catch (_) {}
    }

    // Load cached messages first so conversations open immediately offline.
    try {
      await _db.init();
      _dbReady = true;
      final thread = activeChatOrNull;
      if (thread != null && visible()) {
        final raw = await _db.getMeta('cached_msgs_$chatId');
        if (raw != null && raw.isNotEmpty) {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            final cachedMsgs = decoded.whereType<Map>().map((m) {
              final map = Map<String, dynamic>.from(m);
              return ChatMessage(
                id: (map['id'] ?? '').toString(),
                senderId: (map['sender_id'] ?? '').toString(),
                isMe: map['is_me'] == true,
                text: (map['text'] ?? '').toString(),
                time: (map['time'] ?? '').toString(),
                isRead: map['is_read'] == true,
              );
            }).toList();
            if (cachedMsgs.isNotEmpty) {
              thread.messages
                ..clear()
                ..addAll(cachedMsgs);
            }
          }
        }
        await _appendPendingMessagesToThread(thread);
        notifyListeners();
      }
    } catch (_) {}

    if (!isOnline) return;

    try {
      final messages = await _chatService.fetchMessages(chatId);
      if (!visible()) return;
      final thread = activeChatOrNull!;
      thread.messages
        ..clear()
        ..addAll(messages);
      await _appendPendingMessagesToThread(thread);
      unawaited(cacheThreadMessages(chatId, messages));
      notifyListeners();
      if (!visible()) return;
      _activeChatChannel = _chatService.subscribeToMessages(
        chatId: chatId,
        onNewMessage: (msg) {
          if (!visible()) return;
          final thread = activeChatOrNull!;
          if (thread.messages.any((m) => m.id == msg.id)) return;
          thread.messages.add(msg);
          thread.lastMessage = msg.text;
          thread.time = msg.time;
          unawaited(cacheThreadMessages(chatId, thread.messages));
          notifyListeners();
          if (!msg.isMe) unawaited(markRead());
        },
      );
      await markRead();
    } catch (e) {
      if (!visible()) return;
      final thread = activeChatOrNull!;
      await _appendPendingMessagesToThread(thread);
      if (thread.messages.isEmpty) {
        threadError = SupabaseService.formatError(e);
      }
      notifyListeners();
    }
  }

  Future<void> _refreshActiveThreadMessages(String chatId) async {
    final thread = activeChatOrNull;
    if (thread == null || thread.id != chatId) return;
    try {
      final messages = await _chatService.fetchMessages(chatId);
      thread.messages
        ..clear()
        ..addAll(messages);
      await _appendPendingMessagesToThread(thread);
    } catch (_) {}
  }

  Future<void> _appendPendingMessagesToThread(ChatThread thread) async {
    if (!_dbReady) return;
    final uid = currentUserId ?? '';
    final pending = await _db.getPendingMessages(chatId: thread.id);
    for (final p in pending) {
      if (thread.messages.any((m) => m.id == p.id)) continue;
      thread.messages.add(
        ChatMessage(
          id: p.id,
          senderId: p.senderId.isNotEmpty ? p.senderId : uid,
          isMe: true,
          text: p.content,
          time: formatTimeShort(p.createdAt.toLocal()),
          isRead: false,
          isPending: p.status == MessageSyncStatus.pending,
          isFailed: p.status == MessageSyncStatus.failed,
        ),
      );
    }
  }

  Future<void> sendChatMessage(String rawText) async {
    final text = rawText.trim();
    final chatId = activeChatId;
    final uid = currentUserId ?? '';
    if (text.isEmpty || chatId == null) return;

    final idx = _chats.indexWhere((c) => c.id == chatId);
    final now = DateTime.now().toUtc();
    final clientId = 'pending_${_uuid.v4()}';

    // Try sending directly if online; otherwise queue in SQLite.
    if (isOnline) {
      try {
        final sent = await _chatService.sendMessage(
          chatId: chatId,
          content: text,
        );
        if (idx != -1) {
          if (!_chats[idx].messages.any((m) => m.id == sent.id)) {
            _chats[idx].messages.add(sent);
          }
          _chats[idx].lastMessage = sent.text;
          _chats[idx].time = sent.time;
          notifyListeners();
        }
        return;
      } catch (_) {
        // Fall through and store offline so the user's message is never lost.
      }
    }

    if (_dbReady) {
      await _db.enqueueMessage(
        PendingChatMessage(
          id: clientId,
          chatId: chatId,
          senderId: uid,
          content: text,
          status: MessageSyncStatus.pending,
          createdAt: now,
        ),
      );
      await _refreshPendingCount();
    }

    if (idx != -1) {
      _chats[idx].messages.add(
        ChatMessage(
          id: clientId,
          senderId: uid,
          isMe: true,
          text: text,
          time: formatTimeShort(now.toLocal()),
          isPending: true,
        ),
      );
      _chats[idx].lastMessage = text;
      _chats[idx].time = formatTimeShort(now.toLocal());
    }
    syncStatus = SyncUiStatus.offline;
    isOnline = false;
    notifyListeners();
  }

  void _unsubscribeActiveChat() {
    _threadGeneration++;
    activeChatId = null;
    threadError = null;
    final ch = _activeChatChannel;
    if (ch != null) {
      _chatService.unsubscribe(ch);
      _activeChatChannel = null;
    }
  }
}
