import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/rental_models.dart';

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

enum ProfileTab { listings, rentals }

class BaantLoState extends ChangeNotifier {
  static const List<RentalCategory> categories = [
    RentalCategory(id: 'cars', name: 'Cars & Bikes', emoji: '🚗'),
    RentalCategory(id: 'tools', name: 'Power Tools', emoji: '🛠️'),
    RentalCategory(id: 'devices', name: 'Devices & Cameras', emoji: '📷'),
    RentalCategory(id: 'audio', name: 'Speakers & Projectors', emoji: '📽️'),
    RentalCategory(id: 'camping', name: 'Camping & Sports', emoji: '⛺'),
    RentalCategory(id: 'ladders', name: 'Ladders & Home', emoji: '🪜'),
  ];

  final List<RentalItem> _items = [
    const RentalItem(
      id: 'item-1',
      title: 'Bosch 18V Cordless Drill Kit',
      category: 'tools',
      price: 800,
      distance: 0.6,
      sector: 'F-10 Markaz',
      rating: 4.9,
      owner: 'Usman Tariq',
      whatsapp: '+92 300 5128940',
      responseTime: 'Usually replies in 10 mins',
      condition: 'Like New',
      description:
          'Includes 2 rechargeable batteries, fast charger, and a 24-piece masonry & wood drill bit set. Ideal for home DIY projects.',
      emoji: '🔩',
      mapX: 22,
      mapY: 56,
      isMine: false,
    ),
    const RentalItem(
      id: 'item-2',
      title: 'Honda Civic 2022 RS Turbo',
      category: 'cars',
      price: 8500,
      distance: 1.4,
      sector: 'F-8/3, Islamabad',
      rating: 4.8,
      owner: 'Bilal Ahmed',
      whatsapp: '+92 321 9845120',
      responseTime: 'Usually replies in 15 mins',
      condition: 'Mint Condition',
      description:
          'Well-maintained Civic RS available for daily self-drive or with driver within Islamabad/Rawalpindi. CNIC verification required.',
      emoji: '🚗',
      mapX: 74,
      mapY: 36,
      isMine: false,
    ),
    const RentalItem(
      id: 'item-3',
      title: 'Canon EOS DSLR + 50mm Lens',
      category: 'devices',
      price: 3500,
      distance: 2.1,
      sector: 'E-7 Hillside',
      rating: 5.0,
      owner: 'Hina Malik',
      whatsapp: '+92 333 4412098',
      responseTime: 'Usually replies in 5 mins',
      condition: 'Excellent',
      description:
          'DSLR camera with 50mm portrait lens, 2 batteries, 64GB SD card, and padded camera bag. Great for events & university shoots.',
      emoji: '📷',
      mapX: 68,
      mapY: 18,
      isMine: false,
    ),
    const RentalItem(
      id: 'item-4',
      title: 'Epson Full HD Portable Projector',
      category: 'audio',
      price: 1800,
      distance: 1.2,
      sector: 'G-9/4, Islamabad',
      rating: 4.7,
      owner: 'Hamza Khan',
      whatsapp: '+92 345 8821904',
      responseTime: 'Usually replies in 20 mins',
      condition: 'Good',
      description:
          '3200 lumens bright portable projector with HDMI cable & tripod stand. Perfect for cricket match nights or movie setups.',
      emoji: '📽️',
      mapX: 52,
      mapY: 74,
      isMine: false,
    ),
    const RentalItem(
      id: 'item-5',
      title: '4-Person Waterproof Camping Tent',
      category: 'camping',
      price: 1200,
      distance: 0.4,
      sector: 'F-9 Park Side',
      rating: 4.9,
      owner: 'Ali Raza',
      whatsapp: '+92 301 7765432',
      responseTime: 'Usually replies in 5 mins',
      condition: 'Like New',
      description:
          'Easy-pitch 4-person double-layer tent with rainfly and 2 sleeping mats. Used twice on Margalla & Naran trips.',
      emoji: '⛺',
      mapX: 47,
      mapY: 44,
      isMine: true,
    ),
    const RentalItem(
      id: 'item-6',
      title: '16ft Aluminum Extension Ladder',
      category: 'ladders',
      price: 600,
      distance: 0.9,
      sector: 'F-10/2, Islamabad',
      rating: 4.6,
      owner: 'Kamran Siddiqui',
      whatsapp: '+92 312 6540981',
      responseTime: 'Usually replies in 30 mins',
      condition: 'Sturdy / Good',
      description:
          'Lightweight foldable aluminum ladder, extends up to 16 feet. Great for painting, AC cleaning, or roof access.',
      emoji: '🪜',
      mapX: 18,
      mapY: 36,
      isMine: false,
    ),
    const RentalItem(
      id: 'item-7',
      title: 'JBL PartyBox 110 Speaker',
      category: 'audio',
      price: 2200,
      distance: 1.5,
      sector: 'F-7 Markaz',
      rating: 4.9,
      owner: 'Zainab Noor',
      whatsapp: '+92 300 9981234',
      responseTime: 'Usually replies in 10 mins',
      condition: 'Like New',
      description:
          '160W powerful bass with dynamic LED light ring and wireless mic included. 12-hour battery backup for dholkis & get-togethers.',
      emoji: '🔊',
      mapX: 84,
      mapY: 26,
      isMine: false,
    ),
  ];

  final List<ChatThread> _chats = [
    ChatThread(
      id: 'chat-1',
      itemId: 'item-1',
      itemTitle: 'Bosch 18V Cordless Drill Kit',
      contactName: 'Usman Tariq',
      whatsapp: '+92 300 5128940',
      unread: 1,
      time: '11:42 AM',
      messages: [
        const ChatMessage(
          isMe: true,
          text: 'Assalam-o-Alaikum! Is the Bosch drill available for tomorrow?',
          time: '11:38 AM',
        ),
        const ChatMessage(
          isMe: false,
          text:
              'Walaikum Assalam! Yes, it is fully charged and ready for pickup from F-10.',
          time: '11:42 AM',
        ),
      ],
    ),
    ChatThread(
      id: 'chat-2',
      itemId: 'item-3',
      itemTitle: 'Canon EOS DSLR + 50mm Lens',
      contactName: 'Hina Malik',
      whatsapp: '+92 333 4412098',
      unread: 1,
      time: 'Yesterday',
      messages: [
        const ChatMessage(
          isMe: true,
          text: 'Hi Hina, does the camera rental include a tripod?',
          time: 'Yesterday',
        ),
        const ChatMessage(
          isMe: false,
          text:
              'I can include a lightweight tripod for free if you book for 2+ days!',
          time: 'Yesterday',
        ),
      ],
    ),
  ];

  final List<ActiveRental> _myRentals = [
    const ActiveRental(
      id: 'rent-1',
      itemId: 'item-4',
      title: 'Epson Full HD Portable Projector',
      days: 2,
      total: 3600,
      status: 'Confirmed',
      owner: 'Hamza Khan',
      emoji: '📽️',
    ),
  ];

  AppScreen screen = AppScreen.home;
  AppTab activeTab = AppTab.home;
  String searchQuery = '';
  String selectedCategoryId = 'cars';
  CategorySort categorySort = CategorySort.nearest;
  String? selectedItemId;
  int detailDays = 2;
  AppScreen previousScreen = AppScreen.home;
  String selectedMapPinId = 'item-5';
  String? activeChatId;
  ProfileTab profileTab = ProfileTab.listings;
  bool addPhotoUploaded = false;

  List<RentalItem> get items => List.unmodifiable(_items);
  List<ChatThread> get chats => List.unmodifiable(_chats);
  List<ActiveRental> get myRentals => List.unmodifiable(_myRentals);

  int get totalUnreadChats =>
      _chats.fold(0, (sum, chat) => sum + chat.unread);

  List<RentalItem> get myListings =>
      _items.where((item) => item.isMine).toList();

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
    if (q.isEmpty) return items;
    return _items.where((item) {
      final catName = getCategoryMeta(item.category).name.toLowerCase();
      return item.title.toLowerCase().contains(q) ||
          item.sector.toLowerCase().contains(q) ||
          catName.contains(q);
    }).toList();
  }

  List<RentalItem> get sortedCategoryItems {
    final list = _items
        .where((item) => item.category == selectedCategoryId)
        .toList();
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

  RentalItem get selectedItem => _items.firstWhere(
        (i) => i.id == selectedItemId,
        orElse: () => _items.first,
      );

  RentalItem get selectedMapItem => _items.firstWhere(
        (i) => i.id == selectedMapPinId,
        orElse: () => _items.first,
      );

  ChatThread get activeChat => _chats.firstWhere(
        (c) => c.id == activeChatId,
        orElse: () => _chats.first,
      );

  void navigateTab(AppTab tab) {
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
      case AppTab.profile:
        screen = AppScreen.profile;
    }
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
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

  void changeDetailDays(int delta) {
    detailDays = (detailDays + delta).clamp(1, 14);
    notifyListeners();
  }

  void selectMapPin(String itemId) {
    selectedMapPinId = itemId;
    notifyListeners();
  }

  void toggleAddPhoto() {
    addPhotoUploaded = !addPhotoUploaded;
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
      screen = AppScreen.chat;
      activeTab = AppTab.chat;
    } else {
      screen = AppScreen.home;
      activeTab = AppTab.home;
    }
    notifyListeners();
  }

  void startChatWithItem(String itemId) {
    final item = _items.firstWhere(
      (i) => i.id == itemId,
      orElse: () => _items.first,
    );
    final existingIdx = _chats.indexWhere((c) => c.itemId == item.id);
    late ChatThread thread;
    if (existingIdx != -1) {
      thread = _chats[existingIdx];
    } else {
      thread = ChatThread(
        id: 'chat-${DateTime.now().millisecondsSinceEpoch}',
        itemId: item.id,
        itemTitle: item.title,
        contactName: item.owner,
        whatsapp: item.whatsapp,
        unread: 0,
        time: 'Just now',
        messages: [
          ChatMessage(
            isMe: false,
            text:
                'Assalam-o-Alaikum! Thanks for checking out my ${item.title}. Let me know what dates you need it.',
            time: 'Just now',
          ),
        ],
      );
      _chats.insert(0, thread);
    }
    openChatThread(thread.id);
  }

  void openChatThread(String chatId) {
    final idx = _chats.indexWhere((c) => c.id == chatId);
    if (idx != -1) {
      _chats[idx].unread = 0;
    }
    activeChatId = chatId;
    activeTab = AppTab.chat;
    screen = AppScreen.chatThread;
    notifyListeners();
  }

  void sendChatMessage(String rawText) {
    final text = rawText.trim();
    if (text.isEmpty) return;
    final idx = _chats.indexWhere((c) => c.id == activeChatId);
    if (idx == -1) return;
    _chats[idx].messages.add(
          ChatMessage(isMe: true, text: text, time: 'Now'),
        );
    _chats[idx].time = 'Now';
    notifyListeners();
  }

  void addNewListing({
    required String title,
    required String category,
    required int price,
    required String sector,
    required String whatsapp,
    required String description,
  }) {
    final catMeta = getCategoryMeta(category);
    final rng = Random();
    final newItem = RentalItem(
      id: 'item-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      category: category,
      price: price,
      distance: 0.3,
      sector: sector.isEmpty ? 'F-9, Islamabad' : sector,
      rating: 5.0,
      owner: 'Ali Raza',
      whatsapp: whatsapp.isEmpty ? '+92 301 7765432' : whatsapp,
      responseTime: 'Usually replies in 5 mins',
      condition: 'Like New',
      description: description.isEmpty
          ? 'Available for local pickup in Islamabad.'
          : description,
      emoji: catMeta.emoji,
      mapX: 25 + rng.nextInt(50).toDouble(),
      mapY: 25 + rng.nextInt(50).toDouble(),
      isMine: true,
    );

    _items.insert(0, newItem);
    addPhotoUploaded = false;
    activeTab = AppTab.home;
    screen = AppScreen.home;
    notifyListeners();
  }
}
