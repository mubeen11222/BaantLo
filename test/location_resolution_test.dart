import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:baantlo/data/app_state.dart';
import 'package:baantlo/data/location_coordinates.dart';
import 'package:baantlo/services/auth_service.dart';
import 'package:baantlo/services/device_location_service.dart';
import 'package:baantlo/services/geocoding_service.dart';

class _NoPkce extends Fake implements GotrueAsyncStorage {
  @override
  Future<void> removeItem({required String key}) async {}
}

class _FakeDeviceLocation extends DeviceLocationService {
  final LatLng? fakePoint;
  const _FakeDeviceLocation(this.fakePoint);

  @override
  Future<DeviceLocationResult> getCurrentPosition() async {
    return DeviceLocationResult(point: fakePoint);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String profileSector = 'Fazal Town';

  setUpAll(() async {
    await Supabase.initialize(
      url: 'https://example.invalid',
      publishableKey: 'test',
      httpClient: MockClient((r) async {
        http.Response reply(Object value) => http.Response(
              jsonEncode(value),
              200,
              request: r,
              headers: {'content-type': 'application/json'},
            );
        if (r.url.path == '/auth/v1/token') {
          return reply({
            'access_token': 'tok',
            'token_type': 'bearer',
            'expires_in': 3600,
            'refresh_token': 'ref',
            'user': {
              'id': 'u1',
              'email': 'ahsan@example.invalid',
              'aud': 'authenticated',
              'created_at': '2025-01-01T00:00:00Z',
              'app_metadata': {},
              'user_metadata': {},
            },
          });
        }
        if (r.url.path == '/auth/v1/logout') return reply({});
        if (r.url.path == '/rest/v1/profiles') {
          return reply([
            {
              'id': 'u1',
              'full_name': 'Ahsan',
              'email': 'ahsan@example.invalid',
              'sector': profileSector,
            }
          ]);
        }
        return reply([]);
      }),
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

  tearDown(() async {
    if (AuthService().isAuthenticated) await AuthService().signOut();
  });

  test('LocationCoordinates resolves Fazal Town and E-9 accurately (not F-9)', () {
    final fazal = LocationCoordinates.lookupSector('Fazal Town');
    expect(fazal, isNotNull);
    expect(fazal!.latitude, closeTo(33.5919, 0.01));
    expect(fazal.longitude, closeTo(73.1125, 0.01));
    expect(fazal, isNot(LocationCoordinates.defaultCenter));

    final e9 = LocationCoordinates.lookupSector('E-9, Islamabad');
    expect(e9, isNotNull);
    expect(e9!.latitude, closeTo(33.7133, 0.01));

    final urduSatelliteTown = LocationCoordinates.lookupSector(
      'سٹلائٹ ٹاؤن، بلدیہ عظمی راولپنڈی',
    );
    expect(urduSatelliteTown, isNotNull);
    expect(urduSatelliteTown!.latitude, closeTo(33.6352, 0.01));
    expect(urduSatelliteTown, isNot(LocationCoordinates.defaultCenter));

    final sixthRoad = LocationCoordinates.lookupSector('6th Road, Rawalpindi');
    expect(sixthRoad, isNotNull);
    expect(sixthRoad!.latitude, closeTo(33.6410, 0.01));
  });

  test('Guest has no fake F-9 user dot; signed-in user gets Fazal Town; GPS overrides',
      () async {
    profileSector = 'Fazal Town';
    const gpsPoint = LatLng(33.6123, 73.0891);
    final state = BaantLoState(
      deviceLocationService: const _FakeDeviceLocation(gpsPoint),
      geocodingService: GeocodingService(
        client: MockClient((_) async => http.Response('[]', 200)),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));

    // Guest should NOT show a fake dot in F-9 Park
    expect(state.isAuthenticated, isFalse);
    expect(state.userLocationPoint, isNull);
    expect(state.activeLocationLabel, 'Islamabad & RWP');

    // Picking a filter area as a guest moves userLocationPoint to that area
    state.setLocationFilter('Saddar, Rawalpindi');
    expect(
      state.userLocationPoint,
      LocationCoordinates.lookupSector('Saddar, Rawalpindi'),
    );
    state.setLocationFilter('All Islamabad & Rawalpindi');
    expect(state.userLocationPoint, isNull);

    // Signing in resolves profile sector ("Fazal Town") -> real Fazal Town coords
    await AuthService().signIn(
      email: 'ahsan@example.invalid',
      password: 'password123',
    );
    await state.loadProfile();
    expect(state.userLocationPoint, isNotNull);
    expect(state.userLocationPoint!.latitude, closeTo(33.5919, 0.01));
    expect(state.activeLocationLabel, 'Fazal Town');

    // Triggering live GPS overrides sector with exact GPS coordinates
    final res = await state.detectCurrentLocation();
    expect(res.hasLocation, isTrue);
    expect(state.isUsingLiveGps, isTrue);
    expect(state.userLocationPoint, gpsPoint);

    state.dispose();
  });

  test('Unknown custom profile sector is automatically geocoded via Nominatim',
      () async {
    profileSector = 'Wah Cantt';
    final state = BaantLoState(
      geocodingService: GeocodingService(
        client: MockClient((r) async {
          return http.Response(
            jsonEncode([
              {
                'lat': '33.7715',
                'lon': '72.7511',
                'display_name': 'Wah Cantt, Punjab, Pakistan',
                'address': {'town': 'Wah Cantt'},
              }
            ]),
            200,
          );
        }),
      ),
    );

    await AuthService().signIn(
      email: 'ahsan@example.invalid',
      password: 'password123',
    );
    await state.loadProfile();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(state.userLocationPoint, isNotNull);
    expect(state.userLocationPoint!.latitude, closeTo(33.7715, 0.001));
    expect(state.userLocationPoint!.longitude, closeTo(72.7511, 0.001));

    state.dispose();
  });
}
