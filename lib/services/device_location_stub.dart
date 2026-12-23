import 'device_location_service.dart';

Future<DeviceLocationResult> getCurrentPositionImpl() async {
  return const DeviceLocationResult(
    error: 'Set your sector in Profile or pick your area from the location bar.',
  );
}
