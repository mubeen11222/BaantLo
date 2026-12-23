import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/rental_models.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../services/chat_service.dart';
import '../services/device_location_service.dart';
import '../services/geocoding_service.dart';
import '../services/listing_service.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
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
  final ListingService _listingService = ListingService();
  final StorageService _storageService = StorageService();
  final BookingService _bookingService = BookingService();
  final ChatService _chatService;
  final DeviceLocationService _deviceLocationService;
  final GeocodingService _geocodingService;
  int _threadGeneration = 0;
  String? threadError;

  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _activeChatChannel;
  final Map<String, Future<void>> _pendingReadUpdates = {};
  final Set<String> _sessionReadChatIds = {};
  final Map<String, int> _sessionReadMessageCounts = {};
  final Map<String, LatLng> _geocodedSectorCache = {};
  final Set<String> _geocodingInFlight = {};
  LatLng? _liveGpsPoint;
  String? _liveGpsLabel;
  bool isLocatingUser = false;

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
  })  : _chatService = chatService ?? ChatService(),
        _deviceLocationService =
            deviceLocationService ?? const DeviceLocationService(),
        _geocodingService = geocodingService ?? GeocodingService() {
    _authSub = _authService.authStateChanges.listen((state) {
      if (state.session != null) {
        refreshAll();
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
    refreshAll();
  }

  @override
  void dispose() {
    _itemsRequest++;
    _listingsRequest++;
    _bookingsRequest++;
    _chatsRequest++;
    _profileRequest++;
    _authSub?.cancel();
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
    isLoadingItems = true;
    itemsError = null;
    notifyListeners();
    try {
      final items = await _listingService.fetchAvailableItems();
      if (request != _itemsRequest) return;
      _items = items;
      for (final item in items) {
        if (item.latitude == null || item.longitude == null) {
          _ensureSectorGeocoded(item.sector);
        }
      }
      if (selectedMapItemOrNull == null) selectedMapPinId = '';
    } catch (e) {
      if (request == _itemsRequest) itemsError = SupabaseService.formatError(e);
    } finally {
      if (request == _itemsRequest) {
        isLoadingItems = false;
        notifyListeners();
      }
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
    try {
      final result = await _authService.fetchCurrentProfile();
      if (current()) {
        _currentProfile = result;
        _ensureSectorGeocoded(result?.sector);
      }
    } catch (e) {
      if (current()) profileError = SupabaseService.formatError(e);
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
    try {
      final result = await _listingService.fetchMyListings(uid);
      if (current()) {
        _myListings = result;
        for (final item in result) {
          if (item.latitude == null || item.longitude == null) {
            _ensureSectorGeocoded(item.sector);
          }
        }
      }
    } catch (e) {
      if (current()) listingsError = SupabaseService.formatError(e);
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
    } catch (e) {
      if (current()) chatsError = SupabaseService.formatError(e);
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
    String? resolvedAvatarUrl = avatarUrl;
    if (avatarFile != null) {
      resolvedAvatarUrl = await _storageService.uploadAvatarImage(avatarFile);
    }
    _currentProfile = await _authService.updateProfile(
      fullName: fullName,
      phone: phone,
      sector: sector,
      avatarUrl: resolvedAvatarUrl,
      clearAvatar: clearAvatar,
    );
    _ensureSectorGeocoded(_currentProfile?.sector);
    notifyListeners();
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

  /// Explicit user location for map pin display & distance calculations:
  /// 1. Live GPS (when user granted browser/device location)
  /// 2. Explicitly selected location filter area
  /// 3. Signed-in user's profile sector (local lookup or Nominatim geocoded)
  /// Returns `null` for guests who have not shared GPS or picked an area,
  /// so the map never displays a fake dot inside F-9 Park.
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

  RentalCategory getCategoryMeta(String catId) {
    return categories.firstWhere(
      (c) => c.id == catId,
      orElse: () => categories.first,
    );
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

  Future<void> saveListing({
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
    final uploadedUrls = newImages.isNotEmpty
        ? await _storageService.uploadListingImages(newImages)
        : <String>[];
    final allUrls = [...ownerPhotos(existingImageUrls), ...uploadedUrls];
    final catMeta = getCategoryMeta(category);
    final resolvedSector = sector.trim().isEmpty ? 'F-9, Islamabad' : sector.trim();
    final point = LocationCoordinates.resolveForItem(
      latitude: latitude,
      longitude: longitude,
      sector: resolvedSector,
      applySpread: false,
    );
    final legacy = LocationCoordinates.toLegacyPercent(point);

    if (existingItemId != null) {
      await _listingService.updateListing(
        itemId: existingItemId,
        title: title,
        description: description,
        category: category,
        price: price,
        location: resolvedSector,
        isAvailable: isAvailable,
        condition: condition,
        imageUrls: allUrls,
        mapX: legacy.mapX,
        mapY: legacy.mapY,
        latitude: point.latitude,
        longitude: point.longitude,
      );
      editingItem = null;
    } else {
      await _listingService.createListing(
        title: title,
        description: description.isEmpty
            ? 'Available for local pickup in $resolvedSector.'
            : description,
        category: category,
        price: price,
        location: resolvedSector,
        imageUrls: allUrls,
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
  }

  Future<String> deleteListing(String itemId) async {
    final result = await _listingService.deleteListing(itemId);
    await Future.wait([loadItems(), loadMyListings()]);
    if (screen == AppScreen.detail && selectedItemId == itemId) {
      goBack();
    }
    return result;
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

    // Keep listing visibility synced with active rentals:
    // - Accepting a request hides the item from Home/Map while rented out.
    // - Marking completed restores availability (if no other accepted booking exists).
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

    try {
      final messages = await _chatService.fetchMessages(chatId);
      if (!visible()) return;
      activeChatOrNull!.messages
        ..clear()
        ..addAll(messages);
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
          notifyListeners();
          if (!msg.isMe) unawaited(markRead());
        },
      );
      await markRead();
    } catch (e) {
      if (!visible()) return;
      threadError = SupabaseService.formatError(e);
      notifyListeners();
    }
  }

  Future<void> sendChatMessage(String rawText) async {
    final text = rawText.trim();
    final chatId = activeChatId;
    if (text.isEmpty || chatId == null) return;

    final sent = await _chatService.sendMessage(
      chatId: chatId,
      content: text,
    );
    final idx = _chats.indexWhere((c) => c.id == chatId);
    if (idx != -1) {
      final exists = _chats[idx].messages.any((m) => m.id == sent.id);
      if (!exists) {
        _chats[idx].messages.add(sent);
      }
      _chats[idx].lastMessage = sent.text;
      _chats[idx].time = sent.time;
      notifyListeners();
    }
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
