import 'package:latlong2/latlong.dart';

/// Real-world GPS coordinates for Islamabad & Rawalpindi areas used across
/// BaantLo's interactive map, listing pin placement, and distance sorting.
class LocationCoordinates {
  LocationCoordinates._();

  /// Default map center (F-9 Fatima Jinnah Park, Islamabad).
  static const LatLng defaultCenter = LatLng(33.7000, 73.0250);

  /// OpenStreetMap tile URL template (free, no API key required).
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Package identifier sent in User-Agent header per OSM tile usage policy.
  static const String userAgentPackageName = 'com.example.baantlo';

  static const Distance _distance = Distance();

  static const Map<String, LatLng> sectorCoords = {
    // Islamabad
    'F-6, Islamabad': LatLng(33.7294, 73.0760),
    'F-7, Islamabad': LatLng(33.7215, 73.0561),
    'F-8, Islamabad': LatLng(33.7118, 73.0389),
    'F-9, Islamabad': LatLng(33.7000, 73.0250),
    'F-10, Islamabad': LatLng(33.6938, 73.0124),
    'F-11, Islamabad': LatLng(33.6844, 72.9886),
    'F-17, Islamabad': LatLng(33.6712, 72.8935),
    'E-7, Islamabad': LatLng(33.7322, 73.0470),
    'E-8, Islamabad': LatLng(33.7195, 73.0298),
    'E-9, Islamabad': LatLng(33.7133, 73.0246),
    'E-11, Islamabad': LatLng(33.6976, 72.9718),
    'G-6, Islamabad': LatLng(33.7186, 73.0846),
    'G-7, Islamabad': LatLng(33.7069, 73.0650),
    'G-8, Islamabad': LatLng(33.6997, 73.0493),
    'G-9, Islamabad': LatLng(33.6881, 73.0322),
    'G-10, Islamabad': LatLng(33.6799, 73.0155),
    'G-11, Islamabad': LatLng(33.6689, 72.9990),
    'G-13, Islamabad': LatLng(33.6531, 72.9639),
    'G-14, Islamabad': LatLng(33.6462, 72.9502),
    'G-15, Islamabad': LatLng(33.6352, 72.9275),
    'I-8, Islamabad': LatLng(33.6680, 73.0736),
    'I-9, Islamabad': LatLng(33.6593, 73.0574),
    'I-10, Islamabad': LatLng(33.6470, 73.0382),
    'I-11, Islamabad': LatLng(33.6380, 73.0180),
    'I-14, Islamabad': LatLng(33.6214, 72.9712),
    'H-8, Islamabad': LatLng(33.6794, 73.0645),
    'H-9, Islamabad': LatLng(33.6685, 73.0450),
    'H-11, Islamabad': LatLng(33.6534, 73.0110),
    'H-12, Islamabad': LatLng(33.6458, 72.9922),
    'H-13, Islamabad': LatLng(33.6384, 72.9742),
    'D-12, Islamabad': LatLng(33.6999, 72.9462),
    'B-17, Islamabad': LatLng(33.6865, 72.8258),
    'Blue Area, Islamabad': LatLng(33.7145, 73.0648),
    'DHA Islamabad': LatLng(33.5240, 73.1536),
    'Bahria Town Islamabad': LatLng(33.5284, 73.1128),
    'Bahria Enclave, Islamabad': LatLng(33.6928, 73.2251),
    'Bani Gala, Islamabad': LatLng(33.7165, 73.1620),
    'Chak Shahzad, Islamabad': LatLng(33.6632, 73.1492),
    'Gulberg Greens, Islamabad': LatLng(33.6095, 73.1665),
    'PWD, Islamabad': LatLng(33.5705, 73.1445),
    'Soan Garden, Islamabad': LatLng(33.5632, 73.1560),
    'Korang Town, Islamabad': LatLng(33.5784, 73.1415),
    'Media Town, Islamabad': LatLng(33.5625, 73.1338),
    'Naval Anchorage, Islamabad': LatLng(33.5490, 73.1805),

    // Rawalpindi
    'Fazal Town, Rawalpindi': LatLng(33.5919, 73.1125),
    'Airport Housing Society, Rawalpindi': LatLng(33.5820, 73.1165),
    'Saddar, Rawalpindi': LatLng(33.5973, 73.0528),
    'Satellite Town, Rawalpindi': LatLng(33.6352, 73.0699),
    '6th Road, Rawalpindi': LatLng(33.6410, 73.0736),
    'Chaklala Scheme 3, Rawalpindi': LatLng(33.5882, 73.0933),
    'Bahria Town Phase 1-8, Rawalpindi': LatLng(33.5326, 73.1066),
    'DHA Rawalpindi': LatLng(33.5282, 73.1530),
    'Commercial Market, Rawalpindi': LatLng(33.6391, 73.0654),
    'Shamsabad, Rawalpindi': LatLng(33.6479, 73.0772),
    'Chandni Chowk, Rawalpindi': LatLng(33.6285, 73.0696),
    'Peshawar Road, Rawalpindi': LatLng(33.6111, 73.0209),
    'Adiala Road, Rawalpindi': LatLng(33.5535, 73.0450),
    'Westridge, Rawalpindi': LatLng(33.6105, 73.0160),
    'Tench Bhata, Rawalpindi': LatLng(33.5861, 73.0281),
    'Askari 1-14, Rawalpindi': LatLng(33.5759, 73.0569),
    'Gulzar-e-Quaid, Rawalpindi': LatLng(33.5975, 73.1286),
    'Judicial Colony, Rawalpindi': LatLng(33.5762, 73.1180),
  };

  /// Returns exact [LatLng] for a known sector/area label, or matches by
  /// sector code (e.g. "F-10 Markaz" -> F-10 coordinates).
  static LatLng? lookupSector(String sector) {
    final normalized = sector.trim();
    if (normalized.isEmpty) return null;

    final exact = sectorCoords[normalized];
    if (exact != null) return exact;

    final lower = normalized.toLowerCase();
    for (final entry in sectorCoords.entries) {
      final keyLower = entry.key.toLowerCase();
      final shortName = keyLower.split(',').first.trim();
      if (lower.contains(shortName) || keyLower.contains(lower)) {
        return entry.value;
      }
    }

    // Common Urdu / alternate names returned by reverse geocoders
    if (normalized.contains('سٹلائٹ ٹاؤن') ||
        normalized.contains('سیٹلائٹ ٹاؤن')) {
      return sectorCoords['Satellite Town, Rawalpindi'];
    }
    if (lower.contains('6th road') ||
        lower.contains('sixth road') ||
        normalized.contains('چھٹی سڑک')) {
      return sectorCoords['6th Road, Rawalpindi'];
    }
    if (normalized.contains('فضل ٹاؤن')) {
      return sectorCoords['Fazal Town, Rawalpindi'];
    }
    if (normalized.contains('صدر')) {
      return sectorCoords['Saddar, Rawalpindi'];
    }

    // Match Islamabad sector codes like F-10, G-9, I-8, E-7, H-12, D-12
    final match = RegExp(r'\b([defghi])-?(\d{1,2})\b', caseSensitive: false)
        .firstMatch(lower);
    if (match != null) {
      final code = '${match.group(1)!.toUpperCase()}-${match.group(2)}';
      for (final entry in sectorCoords.entries) {
        if (entry.key.toUpperCase().startsWith('$code,')) {
          return entry.value;
        }
      }
    }

    return null;
  }

  /// Resolves a listing's map position:
  /// 1. Uses explicit `latitude` / `longitude` from Supabase if available.
  /// 2. Otherwise looks up the real Islamabad/Rawalpindi sector coordinates
  ///    and adds a tiny deterministic offset from [seed] so pins in the same
  ///    sector stay individually tappable.
  static LatLng resolveForItem({
    double? latitude,
    double? longitude,
    required String sector,
    String seed = '',
    bool applySpread = true,
  }) {
    if (latitude != null &&
        longitude != null &&
        latitude.isFinite &&
        longitude.isFinite &&
        (latitude.abs() > 0.01 || longitude.abs() > 0.01)) {
      return LatLng(latitude, longitude);
    }

    final base = lookupSector(sector) ?? defaultCenter;
    if (!applySpread || seed.isEmpty) return base;

    final hash = seed.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7fffffff);
    final latOffset = (((hash % 1000) / 1000.0) - 0.5) * 0.006;
    final lngOffset = ((((hash ~/ 1000) % 1000) / 1000.0) - 0.5) * 0.007;
    return LatLng(base.latitude + latOffset, base.longitude + lngOffset);
  }

  /// Finds the closest named Islamabad/Rawalpindi area to a tapped map point.
  static String nearestAreaName(LatLng point) {
    String bestName = 'F-9, Islamabad';
    double bestMeters = double.infinity;

    for (final entry in sectorCoords.entries) {
      final meters = _distance.as(LengthUnit.Meter, point, entry.value);
      if (meters < bestMeters) {
        bestMeters = meters;
        bestName = entry.key;
      }
    }
    return bestName;
  }

  /// Calculates distance in kilometers rounded to 1 decimal place.
  static double distanceKm(LatLng from, LatLng to) {
    final km = _distance.as(LengthUnit.Meter, from, to) / 1000.0;
    return (km * 10).round() / 10.0;
  }

  /// Maps real coordinates into legacy 0–100 `map_x` / `map_y` fields for
  /// backwards compatibility with existing Supabase schema.
  static ({double mapX, double mapY}) toLegacyPercent(LatLng point) {
    const minLat = 33.50;
    const maxLat = 33.76;
    const minLng = 72.93;
    const maxLng = 73.24;

    final x = ((point.longitude - minLng) / (maxLng - minLng)) * 100.0;
    final y = ((maxLat - point.latitude) / (maxLat - minLat)) * 100.0;
    return (
      mapX: x.clamp(8.0, 92.0),
      mapY: y.clamp(8.0, 92.0),
    );
  }
}
