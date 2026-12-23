import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../data/location_coordinates.dart';

class GeocodingPlace {
  final String label;
  final String displayName;
  final LatLng point;

  const GeocodingPlace({
    required this.label,
    required this.displayName,
    required this.point,
  });
}

/// Cross-platform HTTP-based geocoding service powered by OpenStreetMap
/// Nominatim so forward/reverse location lookup works on both Android and Web.
class GeocodingService {
  GeocodingService({http.Client? client}) : _client = client ?? http.Client();

  static const String _nominatimHost = 'nominatim.openstreetmap.org';
  final http.Client _client;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        // Browsers forbid custom User-Agent headers in Fetch requests.
        if (!kIsWeb) 'User-Agent': 'BaantLoApp/1.0 (com.example.baantlo)',
      };

  /// Searches for places matching [query] biased toward Islamabad & Rawalpindi.
  /// Falls back gracefully to local sector lookup if offline or rate-limited.
  Future<List<GeocodingPlace>> searchPlaces(
    String query, {
    int limit = 6,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    try {
      final uri = Uri.https(_nominatimHost, '/search', {
        'q': trimmed,
        'format': 'jsonv2',
        'addressdetails': '1',
        'accept-language': 'en',
        'countrycodes': 'pk',
        'limit': '$limit',
        // Prefer Islamabad / Rawalpindi bounding box without excluding rest of PK
        'viewbox': '72.80,33.80,73.30,33.45',
      });

      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          final parsed = <GeocodingPlace>[];
          for (final entry in decoded) {
            if (entry is! Map<String, dynamic>) continue;
            final lat = double.tryParse(entry['lat']?.toString() ?? '');
            final lon = double.tryParse(entry['lon']?.toString() ?? '');
            if (lat == null || lon == null) continue;
            final displayName =
                (entry['display_name'] ?? trimmed).toString().trim();
            parsed.add(
              GeocodingPlace(
                label: _formatCompactLabel(entry, displayName),
                displayName: displayName,
                point: LatLng(lat, lon),
              ),
            );
          }
          if (parsed.isNotEmpty) return parsed;
        }
      }
    } catch (_) {
      // Fall back to local Twin Cities lookup below.
    }

    return _fallbackLocalSearch(trimmed);
  }

  /// Resolves a human-readable sector/area label for [point] via Nominatim
  /// reverse geocoding, falling back to [LocationCoordinates.nearestAreaName].
  Future<String> reverseGeocode(LatLng point) async {
    try {
      final uri = Uri.https(_nominatimHost, '/reverse', {
        'lat': point.latitude.toStringAsFixed(6),
        'lon': point.longitude.toStringAsFixed(6),
        'format': 'jsonv2',
        'addressdetails': '1',
        'accept-language': 'en',
      });

      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final label = _formatCompactLabel(
            decoded,
            decoded['display_name']?.toString() ?? '',
          );
          if (label.isNotEmpty) return label;
        }
      }
    } catch (_) {
      // Fall back to nearest local Islamabad/Rawalpindi sector.
    }

    return LocationCoordinates.nearestAreaName(point);
  }

  static List<GeocodingPlace> _fallbackLocalSearch(String query) {
    final lower = query.toLowerCase();
    final matches = <GeocodingPlace>[];
    for (final entry in LocationCoordinates.sectorCoords.entries) {
      if (entry.key.toLowerCase().contains(lower)) {
        matches.add(
          GeocodingPlace(
            label: entry.key,
            displayName: '${entry.key}, Pakistan',
            point: entry.value,
          ),
        );
      }
    }
    return matches;
  }

  static String _formatCompactLabel(
    Map<String, dynamic> raw,
    String fallbackDisplay,
  ) {
    final address = raw['address'];
    if (address is Map<String, dynamic>) {
      final neighbourhood = (address['suburb'] ??
              address['neighbourhood'] ??
              address['quarter'] ??
              address['residential'] ??
              address['road'] ??
              raw['name'] ??
              '')
          .toString()
          .trim();
      final city = (address['city'] ??
              address['town'] ??
              address['county'] ??
              address['state_district'] ??
              '')
          .toString()
          .trim();

      if (neighbourhood.isNotEmpty &&
          city.isNotEmpty &&
          !neighbourhood.toLowerCase().contains(city.toLowerCase())) {
        return '$neighbourhood, $city';
      }
      if (neighbourhood.isNotEmpty) return neighbourhood;
      if (city.isNotEmpty) return city;
    }

    final parts = fallbackDisplay
        .split(',')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0]}, ${parts[1]}';
    }
    return parts.isNotEmpty ? parts.first : '';
  }

  void dispose() {
    _client.close();
  }
}
