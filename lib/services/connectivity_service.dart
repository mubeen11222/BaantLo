import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Tracks network interface status AND verifies actual internet reachability
/// so the app can reliably distinguish online, offline, and restored states
/// across both Android and Chrome (Web).
class ConnectivityService {
  final Connectivity _connectivity;
  final Future<bool> Function()? _customProbe;
  final StreamController<bool> _onlineController =
      StreamController<bool>.broadcast();
  final StreamController<void> _restoredController =
      StreamController<void>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _isOnline = true;
  bool _hasCheckedOnce = false;
  Future<bool>? _inFlightCheck;

  ConnectivityService({
    Connectivity? connectivity,
    Future<bool> Function()? reachabilityProbe,
  })  : _connectivity = connectivity ?? Connectivity(),
        _customProbe = reachabilityProbe;

  bool get isOnline => _isOnline;
  bool get hasCheckedOnce => _hasCheckedOnce;

  /// Emits whenever verified online status changes (`true` = online, `false` = offline).
  Stream<bool> get onStatusChanged => _onlineController.stream;

  /// Emits strictly when connectivity transitions from offline -> online.
  Stream<void> get onConnectionRestored => _restoredController.stream;

  Future<void> start() async {
    await checkNow();
    _sub ??= _connectivity.onConnectivityChanged.listen((results) {
      final hasInterface =
          results.any((r) => r != ConnectivityResult.none);
      if (!hasInterface) {
        _setOnline(false);
      } else {
        // Interface came back; verify actual internet reachability.
        unawaited(checkNow());
      }
    });
  }

  Future<bool> checkNow() {
    final existing = _inFlightCheck;
    if (existing != null) return existing;
    final future = _performCheck();
    _inFlightCheck = future;
    future.whenComplete(() {
      if (_inFlightCheck == future) _inFlightCheck = null;
    });
    return future;
  }

  Future<bool> _performCheck() async {
    bool reachable;
    try {
      final results = await _connectivity.checkConnectivity();
      final hasInterface =
          results.any((r) => r != ConnectivityResult.none);
      if (!hasInterface) {
        reachable = false;
      } else if (_customProbe != null) {
        reachable = await _customProbe();
      } else {
        reachable = await _probeSupabase();
      }
    } catch (_) {
      reachable = false;
    }
    _setOnline(reachable);
    return reachable;
  }

  Future<bool> _probeSupabase() async {
    final baseUrl = dotenv.env['SUPABASE_URL']?.trim() ?? '';
    final anonKey = dotenv.env['SUPABASE_PUBLISHABLE_KEY']?.trim() ??
        dotenv.env['SUPABASE_ANON_KEY']?.trim() ??
        '';
    final uri = baseUrl.isNotEmpty
        ? Uri.parse('$baseUrl/rest/v1/')
        : Uri.parse('https://www.google.com/generate_204');

    try {
      final headers = <String, String>{};
      if (baseUrl.isNotEmpty && anonKey.isNotEmpty) {
        headers['apikey'] = anonKey;
      }
      final resp = await http
          .head(uri, headers: headers)
          .timeout(const Duration(seconds: 4));
      // Any HTTP response (even 401/404 from REST root) proves internet & host
      // reachability; only network exceptions/timeouts mean offline.
      return resp.statusCode > 0 && resp.statusCode < 520;
    } catch (_) {
      return false;
    }
  }

  void _setOnline(bool value) {
    if (_onlineController.isClosed || _restoredController.isClosed) return;
    final wasOnline = _isOnline;
    final first = !_hasCheckedOnce;
    _hasCheckedOnce = true;
    _isOnline = value;

    if (first || wasOnline != value) {
      _onlineController.add(value);
      if (!first && !wasOnline && value) {
        _restoredController.add(null);
      }
    }
  }

  void dispose() {
    _sub?.cancel();
    _onlineController.close();
    _restoredController.close();
  }
}
