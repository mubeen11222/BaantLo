import 'package:baantlo/main.dart';
import 'package:baantlo/screens/auth_screen.dart';
import 'package:baantlo/screens/home_screen.dart';
import 'package:baantlo/screens/item_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _UnusedPkceStorage extends Fake implements GotrueAsyncStorage {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requests = <String>[];

  setUpAll(() async {
    await Supabase.initialize(
      url: 'https://example.invalid',
      publishableKey: 'test',
      authOptions: FlutterAuthClientOptions(
        pkceAsyncStorage: _UnusedPkceStorage(),
        localStorage: const EmptyLocalStorage(),
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
      httpClient: MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        return http.Response(
          '[{"id":"1","title":"Test drill","category":"tools","price":150}]',
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });

  tearDownAll(() => Supabase.instance.dispose());

  testWidgets('guests can browse and dismiss sign-in without losing a listing',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 840));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const BaantLoApp());
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
    final app = tester.widget<HomeScreen>(find.byType(HomeScreen)).appState;
    expect(app.items, hasLength(1), reason: '${app.itemsError} $requests');

    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    Future<void> checkLogin(String label) async {
      await tap(label);
      expect(find.byType(AuthScreen), findsOneWidget);
      expect(find.text('jo paas hai, wo baant lo'), findsOneWidget);
      await tap('Back to browsing');
      expect(find.byType(AuthScreen), findsNothing);
    }

    await checkLogin('Earn from idle items →');
    await checkLogin('Chat');
    await checkLogin('Rent Out');
    await tap('Profile');
    expect(find.text('Guest'), findsOneWidget);
    await tap('Browse listings');
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    await tap('Test drill');
    final detail = tester.state(find.byType(ItemDetailScreen));
    for (final label in ['Request Booking', 'Chat in App', 'WhatsApp']) {
      await checkLogin(label);
      expect(tester.state(find.byType(ItemDetailScreen)), same(detail));
    }
    expect(requests, ['GET /rest/v1/items']);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
