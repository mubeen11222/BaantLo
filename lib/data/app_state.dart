import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/rental_models.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../services/chat_service.dart';
import '../services/listing_service.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import '../widgets/location_picker.dart';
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
  final ChatService _chatService = ChatService();

  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _activeChatChannel;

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
  bool isGuestMode = false;

  BaantLoState() {
    _authSub = _authService.authStateChanges.listen((state) {
      if (state.session != null) {
        isGuestMode = false;
        refreshAll();
      } else {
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
    _authSub?.cancel();
    _unsubscribeActiveChat();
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
    isLoadingItems = true;
    itemsError = null;
    notifyListeners();
    try {
      _items = await _listingService.fetchAvailableItems();
      if (_items.isNotEmpty &&
          (selectedMapPinId.isEmpty ||
              !_items.any((i) => i.id == selectedMapPinId))) {
        selectedMapPinId = _items.first.id;
      }
    } catch (e) {
      itemsError = SupabaseService.formatError(e);
    } finally {
      isLoadingItems = false;
      notifyListeners();
    }
  }

  Future<void> loadProfile() async {
    if (!isAuthenticated) return;
    isLoadingProfile = true;
    notifyListeners();
    try {
      _currentProfile = await _authService.fetchCurrentProfile();
    } catch (_) {
      // Handled gracefully in ProfileScreen
    } finally {
      isLoadingProfile = false;
      notifyListeners();
    }
  }

  Future<void> loadMyListings() async {
    final uid = currentUserId;
    if (uid == null) return;
    try {
      _myListings = await _listingService.fetchMyListings(uid);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadBookings() async {
    if (!isAuthenticated) return;
    try {
      final results = await Future.wait([
        _bookingService.fetchMyBookings(),
        _bookingService.fetchIncomingRequests(),
      ]);
      _myBookings = results[0];
      _incomingRequests = results[1];
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadChats() async {
    if (!isAuthenticated) return;
    isLoadingChats = true;
    chatsError = null;
    notifyListeners();
    try {
      final fetched = await _chatService.fetchMyChats();
      // Preserve loaded messages for any active chat
      for (final thread in fetched) {
        final existing = _chats.where((c) => c.id == thread.id).firstOrNull;
        if (existing != null && existing.messages.isNotEmpty) {
          thread.messages.addAll(existing.messages);
        }
      }
      _chats = fetched;
    } catch (e) {
      chatsError = SupabaseService.formatError(e);
    } finally {
      isLoadingChats = false;
      notifyListeners();
    }
  }

  void enterGuestMode() {
    isGuestMode = true;
    loadItems();
    notifyListeners();
  }

  Future<void> signOut() async {
    await _authService.signOut();
    isGuestMode = false;
    screen = AppScreen.home;
    activeTab = AppTab.home;
    notifyListeners();
  }

  Future<void> updateProfile({
    required String fullName,
    required String phone,
    String? sector,
    XFile? avatarFile,
  }) async {
    String? avatarUrl;
    if (avatarFile != null) {
      avatarUrl = await _storageService.uploadAvatarImage(avatarFile);
    }
    _currentProfile = await _authService.updateProfile(
      fullName: fullName,
      phone: phone,
      sector: sector,
      avatarUrl: avatarUrl,
    );
    notifyListeners();
  }

  RentalCategory getCategoryMeta(String catId) {
    return categories.firstWhere(
      (c) => c.id == catId,
      orElse: () => categories.first,
    );
  }

  int countItemsInCategory(String catId) =>
      _items.where((item) => item.category == catId).length;

  List<RentalItem> get filteredHomeItems {
    final q = searchQuery.trim().toLowerCase();
    final locFilter = selectedLocationFilter;
    final filterByLoc = locFilter != TwinCitiesLocations.allFilterLabel;

    return _items.where((item) {
      if (filterByLoc &&
          !item.sector.toLowerCase().contains(locFilter.toLowerCase())) {
        return false;
      }
      if (q.isEmpty) return true;
      final catName = getCategoryMeta(item.category).name.toLowerCase();
      return item.title.toLowerCase().contains(q) ||
          item.sector.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          catName.contains(q);
    }).toList();
  }

  List<RentalItem> get sortedCategoryItems {
    final list =
        _items.where((item) => item.category == selectedCategoryId).toList();
    switch (categorySort) {
      case CategorySort.nearest:
        list.sort((a, b) => a.distance.compareTo(b.distance));
      case CategorySort.lowest:
        list.sort((a, b) => a.price.compareTo(b.price));
      case CategorySort.top:
        list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  RentalItem? get selectedItemOrNull {
    if (_items.isEmpty && _myListings.isEmpty) return null;
    for (final i in _items) {
      if (i.id == selectedItemId) return i;
    }
    for (final i in _myListings) {
      if (i.id == selectedItemId) return i;
    }
    return _items.isNotEmpty ? _items.first : _myListings.first;
  }

  RentalItem? get selectedMapItemOrNull {
    if (_items.isEmpty) return null;
    for (final i in _items) {
      if (i.id == selectedMapPinId) return i;
    }
    return _items.first;
  }

  ChatThread? get activeChatOrNull {
    if (_chats.isEmpty) return null;
    for (final c in _chats) {
      if (c.id == activeChatId) return c;
    }
    return _chats.first;
  }

  void navigateTab(AppTab tab) {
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
    notifyListeners();
  }

  void openCategory(String catId) {
    selectedCategoryId = catId;
    categorySort = CategorySort.nearest;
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
    final allUrls = [...existingImageUrls, ...uploadedUrls];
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

  Future<void> deleteListing(String itemId) async {
    await _listingService.deleteListing(itemId);
    await Future.wait([loadItems(), loadMyListings()]);
    if (screen == AppScreen.detail && selectedItemId == itemId) {
      goBack();
    }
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

  Future<void> updateBookingStatus({
    required String bookingId,
    required String status,
  }) async {
    await _bookingService.updateBookingStatus(
      bookingId: bookingId,
      status: status,
    );
    await loadBookings();
  }

  Future<void> startChatWithItem(RentalItem item) async {
    final thread = await _chatService.getOrCreateChat(item: item);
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

    final messages = await _chatService.fetchMessages(chatId);
    final idx = _chats.indexWhere((c) => c.id == chatId);
    if (idx != -1) {
      _chats[idx].messages
        ..clear()
        ..addAll(messages);
      _chats[idx].unread = 0;
    }
    notifyListeners();

    await _chatService.markChatAsRead(chatId);

    _activeChatChannel = _chatService.subscribeToMessages(
      chatId: chatId,
      onNewMessage: (msg) {
        final chatIdx = _chats.indexWhere((c) => c.id == chatId);
        if (chatIdx == -1) return;
        final exists = _chats[chatIdx].messages.any((m) => m.id == msg.id);
        if (!exists) {
          _chats[chatIdx].messages.add(msg);
          _chats[chatIdx].lastMessage = msg.text;
          _chats[chatIdx].time = msg.time;
          notifyListeners();
          if (!msg.isMe) {
            _chatService.markChatAsRead(chatId);
          }
        }
      },
    );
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
    final ch = _activeChatChannel;
    if (ch != null) {
      _chatService.unsubscribe(ch);
      _activeChatChannel = null;
    }
  }
}
