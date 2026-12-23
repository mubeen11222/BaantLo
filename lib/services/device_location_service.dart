import 'package:latlong2/latlong.dart';
import 'device_location_stub.dart'
    if (dart.library.js_interop) 'device_location_web.dart' as impl;

class DeviceLocationResult {
  final LatLng? point;
  final String? error;

  const DeviceLocationResult({this.point, this.error});

  bool get hasLocation => point != null;
}

/// Cross-platform live GPS reader:
/// - On Chrome / Web: uses the browser Geolocation API (`navigator.geolocation`)
///   via `dart:js_interop` with zero extra native plugins.
/// - On non-web platforms without a native GPS plugin: returns a friendly hint
///   so the app falls back to the user's profile sector / area picker.
class DeviceLocationService {
  const DeviceLocationService();

  Future<DeviceLocationResult> getCurrentPosition() =>
      impl.getCurrentPositionImpl();
}
