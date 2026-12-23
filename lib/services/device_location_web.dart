import 'dart:async';
import 'dart:js_interop';
import 'package:latlong2/latlong.dart';
import 'device_location_service.dart';

@JS('navigator.geolocation')
external _JsGeolocation? get _geolocation;

extension type _JsGeolocation._(JSObject _) implements JSObject {
  external void getCurrentPosition(
    JSFunction success,
    JSFunction error,
    _JsPositionOptions options,
  );
}

extension type _JsPosition._(JSObject _) implements JSObject {
  external _JsCoords get coords;
}

extension type _JsCoords._(JSObject _) implements JSObject {
  external double get latitude;
  external double get longitude;
}

extension type _JsPositionError._(JSObject _) implements JSObject {
  external int get code;
  external String get message;
}

extension type _JsPositionOptions._(JSObject _) implements JSObject {
  external factory _JsPositionOptions({
    bool enableHighAccuracy,
    int timeout,
    int maximumAge,
  });
}

Future<DeviceLocationResult> getCurrentPositionImpl() {
  final geo = _geolocation;
  if (geo == null) {
    return Future.value(
      const DeviceLocationResult(
        error: 'Geolocation is not supported in this browser.',
      ),
    );
  }

  final completer = Completer<DeviceLocationResult>();

  final onSuccess = ((_JsPosition pos) {
    if (completer.isCompleted) return;
    final lat = pos.coords.latitude;
    final lng = pos.coords.longitude;
    if (lat.isFinite && lng.isFinite) {
      completer.complete(DeviceLocationResult(point: LatLng(lat, lng)));
    } else {
      completer.complete(
        const DeviceLocationResult(error: 'Could not read valid GPS coordinates.'),
      );
    }
  }).toJS;

  final onError = ((_JsPositionError err) {
    if (completer.isCompleted) return;
    final msg = switch (err.code) {
      1 => 'Location permission denied. Allow location access in Chrome or set your area in Profile.',
      2 => 'Current location unavailable. Check your device location settings.',
      3 => 'Location request timed out. Try again or set your area in Profile.',
      _ => err.message.isNotEmpty
          ? err.message
          : 'Could not determine your current location.',
    };
    completer.complete(DeviceLocationResult(error: msg));
  }).toJS;

  try {
    geo.getCurrentPosition(
      onSuccess,
      onError,
      _JsPositionOptions(
        enableHighAccuracy: true,
        timeout: 10000,
        maximumAge: 60000,
      ),
    );
  } catch (_) {
    if (!completer.isCompleted) {
      completer.complete(
        const DeviceLocationResult(
          error: 'Could not access browser location.',
        ),
      );
    }
  }

  return completer.future.timeout(
    const Duration(seconds: 12),
    onTimeout: () => const DeviceLocationResult(
      error: 'Location request timed out.',
    ),
  );
}
