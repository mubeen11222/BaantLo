import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:baantlo/models/rental_models.dart';
import 'package:baantlo/models/sync_models.dart';
import 'package:baantlo/services/auth_service.dart';
import 'package:baantlo/services/chat_service.dart';
import 'package:baantlo/services/connectivity_service.dart';
import 'package:baantlo/services/listing_service.dart';
import 'package:baantlo/services/local_database.dart';
import 'package:baantlo/services/local_database_web.dart';
import 'package:baantlo/services/sync_service.dart';
import 'package:baantlo/widgets/connectivity_banner.dart';
import 'package:baantlo/widgets/listing_image.dart';

class FakeConnectivityService extends ConnectivityService {
  bool online;
  FakeConnectivityService({this.online = true})
      : super(reachabilityProbe: () async => online);

  @override
  bool get isOnline => online;

  @override
  Future<bool> checkNow() async => online;
}

class FakeListingService implements ListingService {
  final Map<String, RentalItem> serverItems = {};
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;

  @override
  Future<List<RentalItem>> fetchAvailableItems({
    int limit = 20,
    int offset = 0,
  }) async {
    final all = serverItems.values.where((e) => e.isAvailable).toList();
    if (offset >= all.length) return const [];
    final end = (offset + limit).clamp(0, all.length);
    return all.sublist(offset, end);
  }

  @override
  Future<List<RentalItem>> fetchMyListings(String userId) async =>
      serverItems.values.where((e) => e.ownerId == userId).toList();

  @override
  Future<RentalItem> fetchItemById(String itemId) async {
    final found = serverItems[itemId];
    if (found == null) {
      throw const PostgrestException(message: '0 rows', code: 'PGRST116');
    }
    return found;
  }

  @override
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
    createCalls++;
    final id = 'srv_$createCalls';
    final now = DateTime.now().toUtc();
    final item = RentalItem(
      id: id,
      remoteId: id,
      ownerId: 'user-1',
      title: title,
      description: description,
      category: category,
      price: price,
      priceUnit: priceUnit,
      distance: 0.5,
      sector: location,
      rating: 5.0,
      owner: 'Ali',
      whatsapp: '',
      responseTime: '',
      condition: condition,
      emoji: emoji,
      imageUrls: imageUrls,
      isAvailable: true,
      mapX: mapX,
      mapY: mapY,
      latitude: latitude,
      longitude: longitude,
      isMine: true,
      syncStatus: ListingSyncStatus.synced,
      localUpdatedAt: now,
      serverUpdatedAt: now,
      createdAt: now,
    );
    serverItems[id] = item;
    return item;
  }

  @override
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
    updateCalls++;
    final prev = serverItems[itemId]!;
    final updated = prev.copyWith(
      title: title,
      description: description,
      category: category,
      price: price,
      sector: location,
      isAvailable: isAvailable,
      condition: condition,
      imageUrls: imageUrls ?? prev.imageUrls,
    );
    serverItems[itemId] = updated;
    return updated;
  }

  @override
  Future<void> setItemAvailability({
    required String itemId,
    required bool isAvailable,
  }) async {
    final prev = serverItems[itemId];
    if (prev != null) {
      serverItems[itemId] = prev.copyWith(isAvailable: isAvailable);
    }
  }

  @override
  Future<String> deleteListing(String itemId) async {
    deleteCalls++;
    serverItems.remove(itemId);
    return 'deleted';
  }
}

class FakeAuthService implements AuthService {
  UserProfile? savedProfile;
  int updateCalls = 0;

  @override
  Stream<AuthState> get authStateChanges => const Stream.empty();

  @override
  User? get currentUser => null;

  @override
  bool get isAuthenticated => true;

  @override
  Future<AuthResponse> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}

  @override
  Future<void> ensureProfileExists({
    required String userId,
    required String fullName,
    required String email,
  }) async {}

  @override
  Future<UserProfile?> fetchCurrentProfile() async => savedProfile;

  @override
  Future<UserProfile?> fetchPublicProfile(String userId) async => savedProfile;

  @override
  Future<UserProfile> updateProfile({
    required String fullName,
    required String phone,
    String? sector,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async {
    updateCalls++;
    savedProfile = UserProfile(
      id: 'user-1',
      fullName: fullName,
      email: 'ali@example.com',
      phone: phone,
      sector: sector ?? 'F-9, Islamabad',
      avatarUrl: clearAvatar ? null : avatarUrl,
    );
    return savedProfile!;
  }
}

class FakeChatService implements ChatService {
  final List<String> sentMessages = [];
  bool failNextSend = false;

  @override
  Future<List<ChatThread>> fetchMyChats() async => const [];

  @override
  Future<ChatThread> getOrCreateChat({required RentalItem item}) =>
      throw UnimplementedError();

  @override
  Future<List<ChatMessage>> fetchMessages(String chatId) async => const [];

  @override
  Future<ChatMessage> sendMessage({
    required String chatId,
    required String content,
  }) async {
    if (failNextSend) {
      failNextSend = false;
      throw Exception('Network unavailable');
    }
    sentMessages.add('$chatId:$content');
    return ChatMessage(
      id: 'msg_${sentMessages.length}',
      senderId: 'user-1',
      isMe: true,
      text: content,
      time: '10:00 AM',
    );
  }

  @override
  Future<void> markChatAsRead(String chatId) async {}

  @override
  RealtimeChannel subscribeToMessages({
    required String chatId,
    required void Function(ChatMessage message) onNewMessage,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> unsubscribe(RealtimeChannel channel) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalDatabase db;
  late FakeListingService listingService;
  late FakeAuthService authService;
  late FakeChatService chatService;
  late FakeConnectivityService connectivity;
  late SyncService syncService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = WebLocalDatabase();
    await db.init();
    listingService = FakeListingService();
    authService = FakeAuthService();
    chatService = FakeChatService();
    connectivity = FakeConnectivityService(online: true);
    syncService = SyncService(
      db: db,
      listingService: listingService,
      authService: authService,
      chatService: chatService,
      connectivity: connectivity,
      currentUserIdProvider: () => 'user-1',
    );
  });

  RentalItem makeItem({
    required String id,
    String title = 'Bosch Drill',
    String syncStatus = ListingSyncStatus.pendingCreate,
    List<String> imageUrls = const [],
    DateTime? createdAt,
  }) {
    final ts = createdAt ?? DateTime.now().toUtc();
    return RentalItem(
      id: id,
      ownerId: 'user-1',
      title: title,
      category: 'tools',
      price: 900,
      distance: 0.5,
      sector: 'F-10, Islamabad',
      rating: 4.9,
      owner: 'Ali',
      whatsapp: '',
      responseTime: '',
      condition: 'Good',
      description: 'Works great',
      emoji: '🛠️',
      imageUrls: imageUrls,
      isAvailable: true,
      mapX: 50,
      mapY: 50,
      isMine: true,
      syncStatus: syncStatus,
      localUpdatedAt: ts,
      createdAt: ts,
    );
  }

  group('Lightweight offline-first SQLite & sync', () {
    test('offline text-only listing syncs once without duplicates or local images', () async {
      connectivity.online = false;
      await db.upsertListing(
        makeItem(
          id: 'local_1',
          imageUrls: ['/tmp/local_should_not_upload.jpg'],
        ),
      );

      final cachedOffline = await db.getAvailableListings(currentUserId: 'user-1');
      expect(cachedOffline.length, 1);
      expect(cachedOffline.first.isPendingSync, isTrue);

      connectivity.online = true;
      final first = await syncService.syncAll();
      expect(first.syncedCount, 1);
      expect(listingService.createCalls, 1);
      expect(listingService.serverItems['srv_1']?.imageUrls, isEmpty);

      final second = await syncService.syncAll();
      expect(second.syncedCount, 0);
      expect(listingService.createCalls, 1);
    });

    test('cache enforces maxCachedListings limit and pagination', () async {
      final base = DateTime.utc(2026, 12, 1);
      final many = List.generate(
        75,
        (i) => makeItem(
          id: 'srv_$i',
          title: 'Item $i',
          syncStatus: ListingSyncStatus.synced,
          createdAt: base.add(Duration(minutes: i)),
        ).copyWith(remoteId: 'srv_$i'),
      );

      await db.mergeServerListings(many, ownerId: 'user-1');
      final allCached = await db.getAvailableListings(currentUserId: 'user-1');
      expect(allCached.length, LocalDatabase.maxCachedListings);

      final page1 = await db.getAvailableListings(limit: 10, offset: 0);
      final page2 = await db.getAvailableListings(limit: 10, offset: 10);
      expect(page1.length, 10);
      expect(page2.length, 10);
      expect(page1.first.id, isNot(equals(page2.first.id)));
    });

    test('mergeServerListings preserves pending local edits', () async {
      final server = makeItem(
        id: 'srv_edit',
        title: 'Old Server Title',
        syncStatus: ListingSyncStatus.synced,
      ).copyWith(remoteId: 'srv_edit');
      await db.upsertListing(server);

      await db.upsertListing(
        server.copyWith(
          title: 'Offline Edited Title',
          syncStatus: ListingSyncStatus.pendingUpdate,
        ),
      );

      await db.mergeServerListings([server], ownerId: 'user-1');
      final after = await db.getListingById('srv_edit', currentUserId: 'user-1');
      expect(after?.title, 'Offline Edited Title');
      expect(after?.syncStatus, ListingSyncStatus.pendingUpdate);
    });

    test('offline profile edit caches locally and syncs when online', () async {
      connectivity.online = false;
      const profile = UserProfile(
        id: 'user-1',
        fullName: 'Ali Updated',
        email: 'ali@example.com',
        phone: '+92 300 1112223',
        sector: 'G-11, Islamabad',
      );
      await db.saveProfile(profile, syncStatus: ProfileSyncStatus.pendingUpdate);
      expect(
        await db.getProfileSyncStatus('user-1'),
        ProfileSyncStatus.pendingUpdate,
      );
      expect((await db.getProfile('user-1'))?.fullName, 'Ali Updated');

      connectivity.online = true;
      final summary = await syncService.syncAll();
      expect(summary.syncedCount, 1);
      expect(authService.updateCalls, 1);
      expect(await db.getProfileSyncStatus('user-1'), ProfileSyncStatus.synced);
    });

    test('offline chat messages prevent duplicates, preserve on failure, remove on sync', () async {
      final msg = PendingChatMessage(
        id: 'client_msg_1',
        chatId: 'chat_1',
        senderId: 'user-1',
        content: 'Is this still available?',
        createdAt: DateTime.now().toUtc(),
      );

      await db.enqueueMessage(msg);
      await db.enqueueMessage(msg); // Duplicate enqueue ignored
      expect((await db.getPendingMessages()).length, 1);

      // Failure preserves the message in SQLite.
      chatService.failNextSend = true;
      final failSummary = await syncService.syncAll();
      expect(failSummary.failedCount, 1);
      final stillQueued = await db.getPendingMessages();
      expect(stillQueued.length, 1);
      expect(stillQueued.first.status, MessageSyncStatus.failed);
      expect(stillQueued.first.retryCount, 1);

      // Success uploads and removes from pending queue.
      final okSummary = await syncService.syncAll();
      expect(okSummary.syncedCount, 1);
      expect(chatService.sentMessages, ['chat_1:Is this still available?']);
      expect(await db.getPendingMessages(), isEmpty);
    });
  });

  group('UI offline placeholders & banner', () {
    testWidgets('ListingImage renders placeholder for non-network paths', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ListingImage(
              source: '/local/offline/path.jpg',
              fallbackIcon: Icons.image_not_supported_outlined,
            ),
          ),
        ),
      );
      expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
    });

    testWidgets('ConnectivityBanner renders offline, syncing, completed, failed', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ConnectivityBanner(status: SyncUiStatus.offline, pendingCount: 2),
                ConnectivityBanner(status: SyncUiStatus.syncing, pendingCount: 1),
                ConnectivityBanner(status: SyncUiStatus.completed),
                ConnectivityBanner(status: SyncUiStatus.failed),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Offline · 2 pending changes'), findsOneWidget);
      expect(find.text('Syncing 1 change…'), findsOneWidget);
      expect(find.text('Sync completed'), findsOneWidget);
      expect(find.text('Sync failed · tap to retry'), findsOneWidget);
    });
  });
}
