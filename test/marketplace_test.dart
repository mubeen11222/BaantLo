import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:baantlo/data/app_state.dart';
import 'package:baantlo/main.dart';
import 'package:baantlo/models/rental_models.dart';
import 'package:baantlo/screens/home_screen.dart';
import 'package:baantlo/screens/profile_screen.dart';
import 'package:baantlo/widgets/margalla_skyline.dart';
import 'package:baantlo/services/auth_service.dart';
import 'package:baantlo/services/booking_service.dart';
import 'package:baantlo/services/chat_service.dart';
import 'package:baantlo/services/geocoding_service.dart';
import 'package:baantlo/services/listing_service.dart';
import 'package:baantlo/services/storage_service.dart';
import 'package:baantlo/widgets/whatsapp_sheet.dart';
import 'package:baantlo/widgets/item_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _NoPkce extends Fake implements GotrueAsyncStorage {
  @override
  Future<void> removeItem({required String key}) async {}
}

const _profile = {
  'id': 'me',
  'full_name': 'Test Renter',
  'email': 'qa@example.invalid',
};
const _other = {
  'id': 'other',
  'full_name': 'Test Owner',
  'phone': '03001234567',
};
const _item = {
  'id': 'a',
  'owner_id': 'other',
  'title': 'Drill',
  'price': 200,
  'category': 'tools',
  'distance': 2.0,
  'rating': 4.9,
  'location': 'F-9, Islamabad',
  'profiles': _other,
};
const _chat = {
  'id': 'c',
  'item_id': 'a',
  'owner_id': 'other',
  'renter_id': 'me',
  'owner': _other,
  'items': _item,
};
const _user = {
  'id': 'me',
  'email': 'qa@example.invalid',
  'aud': 'authenticated',
  'created_at': '2025-01-01T00:00:00Z',
  'app_metadata': {},
  'user_metadata': {},
};

class _Channel extends Fake implements RealtimeChannel {}

class _TestChat extends ChatService {
  int reads = 0;
  int closed = 0;
  int subscriptions = 0;
  late void Function(ChatMessage) receive;
  Completer<List<ChatMessage>>? delayed;
  @override
  Future<List<ChatMessage>> fetchMessages(String chatId) async =>
      delayed?.future ?? super.fetchMessages(chatId);
  @override
  Future<void> markChatAsRead(String chatId) async {
    reads++;
  }

  @override
  RealtimeChannel subscribeToMessages({
    required String chatId,
    required void Function(ChatMessage) onNewMessage,
  }) {
    subscriptions++;
    receive = onNewMessage;
    return _Channel();
  }

  @override
  Future<void> unsubscribe(RealtimeChannel channel) async {
    closed++;
  }
}

// No real credentials or remote writes.
class _Backend {
  final calls = <http.Request>[];
  bool conflict = false;
  bool failItems = false;
  bool hideSecond = false;
  bool failPrivate = false;
  Map<String, dynamic>? rental;
  Map<String, dynamic>? incoming;
  Future<http.Response> handle(http.Request r) async {
    calls.add(r);
    final path = r.url.path;
    final query = r.url.queryParameters;
    http.Response reply(Object value, [int status = 200]) => http.Response(
      jsonEncode(value),
      status,
      request: r,
      headers: {'content-type': 'application/json'},
    );
    if (path.startsWith('/storage/v1/object/')) {
      return reply({'Key': path, 'Id': 'photo'});
    }
    Map<String, dynamic> body() => jsonDecode(r.body) as Map<String, dynamic>;
    if (failPrivate &&
        (path.endsWith('/chats') ||
            path.endsWith('/bookings') ||
            (path.endsWith('/items') && query.containsKey('owner_id')))) {
      return reply({'message': 'Offline', 'code': 'TEST'}, 400);
    }
    switch ('${r.method} $path') {
      case 'POST /auth/v1/signup':
        return reply(_user);
      case 'POST /auth/v1/token':
        if (body()['password'] == 'incorrect') {
          return reply({
            'error': 'invalid_grant',
            'error_description': 'Invalid credentials',
          }, 400);
        }
        return reply({
          'access_token': 'test-session',
          'token_type': 'bearer',
          'expires_in': 3600,
          'refresh_token': 'test-refresh',
          'user': _user,
        });
      case 'POST /auth/v1/logout':
        return reply({});
      case 'GET /rest/v1/profiles':
        return reply([_profile]);
      case 'PATCH /rest/v1/profiles':
        return reply({..._profile, ...body()});
      case 'GET /rest/v1/items':
        if (failItems) {
          return reply({'message': 'Offline', 'code': 'TEST'}, 400);
        }
        if (query.containsKey('owner_id')) return reply([]);
        return reply([
          _item,
          if (!hideSecond)
            {
              ..._item,
              'id': 'b',
              'price': 100,
              'title': 'Hammer',
              'distance': 1,
              'rating': 4.2,
              'location': 'F-10, Islamabad',
            },
        ]);
      case 'POST /rest/v1/items':
      case 'PATCH /rest/v1/items':
        return reply({'id': 'new', 'owner_id': 'me', ...body()});
      case 'POST /rest/v1/rpc/remove_listing':
        return reply('archived');
      case 'GET /rest/v1/bookings':
        if (query.containsKey('renter_id')) return reply([?rental]);
        if (query.containsKey('owner_id')) return reply([?incoming]);
        return reply(
          conflict && query.containsKey('item_id')
              ? [
                  {'id': 'busy'},
                ]
              : [],
        );
      case 'POST /rest/v1/bookings':
        rental = {'id': 'booking', 'items': _item, 'owner': _other, ...body()};
        return reply(rental!);
      case 'PATCH /rest/v1/bookings':
        if (query['id'] == 'eq.incoming') {
          incoming = {...?incoming, ...body()};
          return reply(incoming!);
        }
        rental = {...?rental, ...body()};
        return reply(rental!);
      case 'GET /rest/v1/chats':
        return reply(query.containsKey('item_id') ? [] : [_chat]);
      case 'POST /rest/v1/chats':
        return reply(_chat);
      case 'PATCH /rest/v1/chats':
      case 'PATCH /rest/v1/messages':
        return reply([]);
      case 'GET /rest/v1/messages':
        return reply([
          {'id': 'm', 'sender_id': 'other', 'content': 'Hello'},
        ]);
      case 'POST /rest/v1/messages':
        return reply({'id': 'sent', ...body()});
      default:
        throw StateError('Unexpected ${r.method} $path');
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final api = _Backend();
  setUpAll(() async {
    await Supabase.initialize(
      url: 'https://example.invalid',
      publishableKey: 'test',
      httpClient: MockClient(api.handle),
      authOptions: FlutterAuthClientOptions(
        localStorage: const EmptyLocalStorage(),
        pkceAsyncStorage: _NoPkce(),
        autoRefreshToken: false,
        detectSessionInUri: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
  });
  tearDownAll(() => Supabase.instance.dispose());
  setUp(() {
    api.calls.clear();
    api.hideSecond = api.failPrivate = false;
    api.rental = api.incoming = null;
    api.conflict = false;
    api.failItems = false;
  });
  tearDown(() async {
    if (AuthService().isAuthenticated) await AuthService().signOut();
  });
  Future<void> login() async {
    await AuthService().signIn(
      email: 'qa@example.invalid',
      password: 'test-password',
    );
  }

  test(
    'account creation, invalid login, sign-in, profile update and logout',
    () async {
      final auth = AuthService();
      final signup = await auth.signUp(
        name: 'Test Renter',
        email: 'qa@example.invalid',
        password: 'test-password',
      );
      expect(signup.session, isNull);
      expect(
        jsonDecode(api.calls.first.body)['data']['full_name'],
        'Test Renter',
      );
      await expectLater(
        auth.signIn(email: 'qa@example.invalid', password: 'incorrect'),
        throwsA(isA<AuthException>()),
      );
      await login();
      expect((await auth.fetchCurrentProfile())?.fullName, 'Test Renter');
      final updated = await auth.updateProfile(
        fullName: ' New Name ',
        phone: ' 03000000000 ',
        sector: 'F-9, Islamabad',
      );
      expect(updated.fullName, 'New Name');
      expect(updated.phone, '03000000000');
      await auth.signOut();
      expect(auth.isAuthenticated, isFalse);
    },
  );

  test('listing create, edit, pause and owner-scoped delete', () async {
    await login();
    final listings = ListingService();
    final item = await listings.createListing(
      title: ' Tripod ',
      description: 'Stand',
      category: 'devices',
      price: 350,
      location: 'F-9',
      imageUrls: ['photo'],
      latitude: 33.7,
      longitude: 73.0,
    );
    expect(item.isMine, isTrue);
    expect(item.title, 'Tripod');
    expect(item.latitude, 33.7);
    final edited = await listings.updateListing(
      itemId: item.id,
      title: item.title,
      description: 'New',
      category: 'devices',
      price: 400,
      location: 'F-9',
      isAvailable: false,
      imageUrls: [],
    );
    expect(edited.price, 400);
    expect(edited.isAvailable, isFalse);
    expect(edited.imageUrls, isEmpty);
    expect(await listings.deleteListing(item.id), 'archived');
    expect(api.calls.last.url.path, '/rest/v1/rpc/remove_listing');
    expect(jsonDecode(api.calls.last.body), {'listing_id': 'new'});
    expect(api.calls.any((call) => call.method == 'DELETE'), isFalse);
  });

  test(
    'listing and avatar uploads use owner folders and reject empty images',
    () async {
      await login();
      final storage = StorageService();
      final file = XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        name: 'sample photo.png',
        mimeType: 'image/png',
      );
      expect(
        await storage.uploadListingImage(file),
        contains('/listing-images/me/'),
      );
      expect(
        await storage.uploadAvatarImage(file),
        contains('/listing-images/me/avatar_'),
      );
      await expectLater(
        storage.uploadListingImage(
          XFile.fromData(Uint8List(0), name: 'empty.png'),
        ),
        throwsA(isA<StorageException>()),
      );
    },
  );

  test(
    'booking guards, date overlap, inclusive pricing and status requests',
    () async {
      final bookings = BookingService();
      final item = RentalItem.fromMap(_item);
      final start = DateTime.now().add(const Duration(days: 3));
      final end = start.add(const Duration(days: 2));
      Future<BookingRecord> book(
        DateTime from,
        DateTime to, [
        RentalItem? target,
      ]) => bookings.createBooking(
        item: target ?? item,
        startDate: from,
        endDate: to,
      );
      await expectLater(book(start, end), throwsA(isA<AuthException>()));
      await login();
      await expectLater(
        book(start, end, RentalItem.fromMap({..._item, 'owner_id': 'me'})),
        throwsA(containsMessage('own listing')),
      );
      await expectLater(
        book(start.subtract(const Duration(days: 6)), end),
        throwsA(containsMessage('past')),
      );
      await expectLater(book(end, start), throwsA(containsMessage('End date')));
      api.conflict = true;
      await expectLater(book(start, end), throwsA(containsMessage('overlap')));
      expect(
        api.calls.where(
          (r) => r.method == 'POST' && r.url.path.endsWith('/bookings'),
        ),
        isEmpty,
      );
      api.conflict = false;
      final result = await book(start, end);
      expect(result.days, 3);
      expect(result.totalPrice, 600);
      expect(result.status, 'pending');
      expect((await book(start, start)).totalPrice, 200);
    },
  );

  test(
    'chat creation, unread counts, history, send, preview and read receipt',
    () async {
      await login();
      final chat = ChatService();
      await expectLater(
        chat.getOrCreateChat(
          item: RentalItem.fromMap({..._item, 'owner_id': 'me'}),
        ),
        throwsA(containsMessage('yourself')),
      );
      final thread = await chat.getOrCreateChat(
        item: RentalItem.fromMap(_item),
      );
      expect(thread.contactName, 'Test Owner');
      expect(thread.messages.single.text, 'Hello');
      expect((await chat.fetchMyChats()).single.unread, 1);
      final sent = await chat.sendMessage(
        chatId: thread.id,
        content: '  Test  ',
      );
      expect(sent.text, 'Test');
      expect(sent.isMe, isTrue);
      expect(jsonDecode(api.calls.last.body)['last_message'], 'Test');
      await chat.markChatAsRead(thread.id);
      expect(api.calls.last.url.queryParameters['sender_id'], 'neq.me');
      expect(jsonDecode(api.calls.last.body)['is_read'], true);
    },
  );

  test('geocoding falls back to local sectors when offline', () async {
    final geo = GeocodingService(
      client: MockClient((r) async => http.Response('', 503)),
    );
    final places = await geo.searchPlaces('F-9');
    expect(places, isNotEmpty);
    expect(await geo.reverseGeocode(places.first.point), contains('F-9'));
    expect(await geo.searchPlaces('   '), isEmpty);
  });

  testWidgets(
    'home search, location, sort modes and category back navigation',
    (tester) async {
      await tester.pumpWidget(const BaantLoApp());
      await tester.pumpAndSettle();
      final state = tester.widget<HomeScreen>(find.byType(HomeScreen)).appState;
      await tester.enterText(find.byType(TextField), ' DRILL ');
      await tester.pump();
      expect(state.filteredHomeItems.single.title, 'Drill');
      state.setSearchQuery('nothing matches');
      expect(state.filteredHomeItems, isEmpty);
      state.setSearchQuery('');
      state.setLocationFilter('F-10, Islamabad');
      expect(state.filteredHomeItems.single.title, 'Hammer');
      state.openCategory('tools');
      expect(state.countItemsInCategory('tools'), 1);
      expect(state.sortedCategoryItems.single.title, 'Hammer');
      state.setLocationFilter('All Islamabad & Rawalpindi');
      state.openCategory('tools');
      // Stored distances intentionally disagree with the actual coordinates.
      expect(state.sortedCategoryItems.first.title, 'Drill');
      state.setCategorySort(CategorySort.top);
      expect(state.sortedCategoryItems.first.title, 'Drill');
      state.setCategorySort(CategorySort.lowest);
      expect(state.sortedCategoryItems.first.title, 'Hammer');
      state.goBack();
      expect(state.screen, AppScreen.home);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('guests request only public owner data and invalid numbers stay unavailable', () async {
    final items = await ListingService().fetchAvailableItems();
    expect(
      api.calls.last.url.queryParameters['select'],
      isNot(contains('phone')),
    );
    expect(items.first.whatsapp, isEmpty);
    expect(items.first.responseTime, isEmpty);
    expect(
      RentalItem.fromMap({'id': 'm'}, currentUserId: 'me').whatsapp,
      isEmpty,
    );
    for (final bad in ['', '123', '+92 300 0000000', '03abc001234567']) {
      expect(hasWhatsAppNumber(bad), isFalse);
    }
    expect(hasWhatsAppNumber('0300-1234567'), isTrue);
  });

  testWidgets(
    'missing item never substitutes another listing or booking action',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const BaantLoApp());
      await tester.pumpAndSettle();
      final state = tester.widget<HomeScreen>(find.byType(HomeScreen)).appState;
      state.openItemDetail('b');
      await tester.pumpAndSettle();
      expect(find.text('Hammer'), findsOneWidget);
      expect(find.textContaining('Verified'), findsNothing);
      expect(find.textContaining('Usually replies'), findsNothing);
      final km = state.distanceKm(state.selectedItemOrNull!).toStringAsFixed(1);
      expect(find.textContaining('$km km away'), findsOneWidget);
      await tester.ensureVisible(find.text('Open Map →'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Map →'));
      await tester.pumpAndSettle();
      expect(state.screen, AppScreen.map);
      expect(find.text('Hammer'), findsOneWidget);
      expect(find.text('$km km'), findsOneWidget);
      state.openItemDetail('b');
      await tester.pumpAndSettle();
      api.hideSecond = true;
      await state.loadItems();
      await tester.pumpAndSettle();
      expect(state.items.single.title, 'Drill');
      expect(state.selectedItemOrNull, isNull);
      expect(state.selectedMapItemOrNull, isNull);
      expect(find.text('Item not found.'), findsOneWidget);
      expect(find.text('Request Booking'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'private failures display a retry rather than empty or stale results',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await login();
      await tester.pumpWidget(const BaantLoApp());
      await tester.pumpAndSettle();
      final state = tester.widget<HomeScreen>(find.byType(HomeScreen)).appState;
      expect(state.chats.single.contactName, 'Test Owner');
      api.failPrivate = true;
      state.navigateTab(AppTab.profile);
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not load listings'), findsOneWidget);
      state.setProfileTab(ProfileTab.rentals);
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not load bookings'), findsOneWidget);
      expect(find.text('No rental bookings yet.'), findsNothing);
      api.failPrivate = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('No rental bookings yet.'), findsOneWidget);
      api.failPrivate = true;
      state.navigateTab(AppTab.chat);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Could not load conversations'),
        findsOneWidget,
      );
      expect(find.text('Test Owner'), findsNothing);
      api.failPrivate = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Test Owner'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('leaving a chat stops read receipts and late subscriptions', (
    tester,
  ) async {
    await login();
    final service = _TestChat();
    final state = BaantLoState(chatService: service);
    await tester.pumpAndSettle();
    await state.openChatThread('c');
    expect(service.reads, 1);
    state.navigateTab(AppTab.home);
    expect(service.closed, 1);
    expect(state.activeChatOrNull, isNull);
    service.receive(
      const ChatMessage(id: 'new', isMe: false, text: 'Late', time: 'now'),
    );
    expect(service.reads, 1);
    service.delayed = Completer<List<ChatMessage>>();
    final opening = state.openChatThread('c');
    state.navigateTab(AppTab.map);
    service.delayed!.complete([]);
    await opening;
    expect(service.reads, 1);
    expect(service.subscriptions, 1);
    state.dispose();
  });

  testWidgets('Margalla feed combines filters and sorting at phone widths', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [320.0, 390.0, 440.0]) {
      await tester.binding.setSurfaceSize(Size(width, 720));
      await tester.pumpWidget(const BaantLoApp());
      await tester.pumpAndSettle();
      expect(find.byType(RentalItemCard), findsNWidgets(2));
      expect(tester.getTopLeft(find.text('Drill')).dy, lessThan(650));
      expect(
        tester.getTopLeft(find.text('Drill')).dx,
        lessThan(tester.getTopLeft(find.text('Hammer')).dx),
      );
      await tester.tap(find.text('Nearest'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lowest price').last);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Hammer')).dx,
        lessThan(tester.getTopLeft(find.text('Drill')).dx),
      );
      await tester.tap(find.byTooltip('More categories'));
      await tester.pumpAndSettle();
      expect(find.text('Devices'), findsOneWidget);
      await tester.tap(find.text('Camping'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Fewer categories'));
      await tester.pumpAndSettle();
      expect(find.text('Devices'), findsNothing);
      expect(find.text('Camping'), findsWidgets);
      expect(find.text('No matching items found'), findsOneWidget);
      await tester.tap(find.text('Tools'));
      await tester.enterText(find.byType(TextField), 'Drill');
      await tester.pumpAndSettle();
      expect(find.byType(RentalItemCard), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.byType(RentalItemCard), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('failed listing fetch can be retried', (tester) async {
    api.failItems = true;
    await tester.pumpWidget(const BaantLoApp());
    await tester.pumpAndSettle();
    final state = tester.widget<HomeScreen>(find.byType(HomeScreen)).appState;
    expect(state.itemsError, contains('Offline'));
    await tester.scrollUntilVisible(
      find.text('Retry'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView).first,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    api.failItems = false;
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(state.itemsError, isNull);
    expect(state.items, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('login resumes Rent Out, validates price and publishes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(500, 1500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const BaantLoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rent Out'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'qa@example.invalid',
    );
    await tester.enterText(find.byType(TextFormField).last, 'test-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Log In'));
    await tester.pumpAndSettle();
    final publish = find.text('Publish Rental Ad');
    expect(publish, findsOneWidget);
    await tester.tap(publish);
    await tester.pumpAndSettle();
    expect(find.text('Please enter an item name.'), findsWidgets);
    await tester.enterText(find.byType(TextField).first, 'Saw');
    await tester.enterText(find.byType(TextField).at(1), '49');
    await tester.tap(publish);
    await tester.pumpAndSettle();
    expect(find.textContaining('min Rs 50'), findsWidgets);
    await tester.enterText(find.byType(TextField).at(1), '50');
    await tester.tap(publish);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    final posted = api.calls.singleWhere(
      (r) => r.method == 'POST' && r.url.path.endsWith('/items'),
    );
    expect(jsonDecode(posted.body)['price'], 50);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'signed-in listing, booking, WhatsApp sheet, profile and logout',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await login();
      await tester.pumpWidget(const BaantLoApp());
      await tester.pumpAndSettle();
      final state = tester.widget<HomeScreen>(find.byType(HomeScreen)).appState;
      Future<void> tap(String text) async {
        await tester.tap(find.text(text).first);
        await tester.pumpAndSettle();
      }

      state.openItemDetail('a');
      await tester.pumpAndSettle();
      await tap('WhatsApp');
      expect(find.text('Continue on WhatsApp'), findsOneWidget);
      await tap('Cancel');
      await tap('Request Booking');
      expect(find.textContaining('Booking request sent'), findsOneWidget);
      await tap('Chat');
      expect(find.text('Test Owner'), findsOneWidget);
      await tap('Profile');
      expect(find.text('Test Renter'), findsOneWidget);
      await tap('My Rentals');
      expect(find.text('PENDING'), findsOneWidget);
      await tap('Cancel');
      expect(find.text('CANCELLED'), findsOneWidget);
      await tap('Requests');
      expect(find.text('No incoming booking requests yet.'), findsOneWidget);
      api.incoming = {
        ...?api.rental,
        'id': 'incoming',
        'status': 'pending',
        'renter_id': 'other',
        'owner_id': 'me',
        'renter': _other,
        'owner': _profile,
        'item_id': 'mine',
        'items': {'title': 'My camera'},
      };
      await state.loadBookings();
      await tester.pumpAndSettle();
      await tap('Accept');
      expect(find.text('ACCEPTED'), findsOneWidget);
      await tap('Mark Completed');
      expect(find.text('COMPLETED'), findsOneWidget);
      api.incoming = {...?api.incoming, 'status': 'pending'};
      await state.loadBookings();
      await tester.pumpAndSettle();
      await tap('Reject');
      expect(find.text('REJECTED'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pumpAndSettle();
      expect(state.isAuthenticated, isFalse);
      expect(state.currentProfile, isNull);
      expect(state.chats, isEmpty);
      expect(find.byType(HomeScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'reading a chat clears unread badge, floating item card opens ad, and contact profile opens',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(440, 860));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await login();
      await tester.pumpWidget(const BaantLoApp());
      await tester.pumpAndSettle();
      final state = tester.widget<HomeScreen>(find.byType(HomeScreen)).appState;

      // Unread count starts at 1 from mock backend
      expect(state.totalUnreadChats, 1);
      state.navigateTab(AppTab.chat);
      await tester.pumpAndSettle();
      expect(find.text('Test Owner'), findsOneWidget);

      // Open thread -> unread clears to 0
      await tester.tap(find.text('Test Owner'));
      await tester.pumpAndSettle();
      expect(state.totalUnreadChats, 0);

      // Floating listing reference card is visible and clickable to open Item Detail
      expect(find.text('RENTING ITEM'), findsOneWidget);
      expect(find.text('View Ad'), findsOneWidget);
      await tester.tap(find.text('View Ad'));
      await tester.pumpAndSettle();
      expect(state.screen, AppScreen.detail);
      expect(find.text('Drill'), findsOneWidget);

      // Back from Item Detail returns directly to the Chat Thread
      state.goBack();
      await tester.pumpAndSettle();
      expect(state.screen, AppScreen.chatThread);

      // Clicking other person's header opens their Public Profile sheet
      await tester.tap(find.text('Tap to view profile'));
      await tester.pumpAndSettle();
      expect(find.text('Active Ads'), findsOneWidget);
      expect(find.text('03001234567'), findsOneWidget);

      // Dismiss sheet & go back to Messages -> unread stays 0
      await tester.tap(find.byTooltip('Close profile'));
      await tester.pumpAndSettle();
      state.goBack();
      await tester.pumpAndSettle();
      expect(state.screen, AppScreen.chat);
      expect(state.totalUnreadChats, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 55));
      await tester.pump(const Duration(seconds: 10));
    },
  );

  testWidgets('profile hero anchors flush at top with BaantLo heading and skyline', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await login();
    for (final width in [340.0, 440.0]) {
      await tester.binding.setSurfaceSize(Size(width, 820));
      await tester.pumpWidget(const BaantLoApp());
      await tester.pumpAndSettle();
      final state = tester.widget<HomeScreen>(find.byType(HomeScreen)).appState;
      state.navigateTab(AppTab.profile);
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(MargallaSkyline), findsOneWidget);
      expect(find.text('PROFILE'), findsOneWidget);
      expect(find.text('Test Renter'), findsOneWidget);
      // Verify no blank top gap (hero anchored flush at top of viewport)
      expect(tester.getTopLeft(find.byType(ProfileScreen)).dy, 0.0);
      expect(tester.getTopLeft(find.text('PROFILE')).dy, lessThan(36.0));
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('login and signup validate required fields locally', (
    tester,
  ) async {
    await tester.pumpWidget(const BaantLoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Log In'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(api.calls.where((r) => r.method == 'POST'), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Matcher containsMessage(String value) =>
    predicate<Object>((error) => error.toString().contains(value));
