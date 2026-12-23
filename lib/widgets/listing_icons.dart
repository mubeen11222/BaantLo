import 'package:flutter/material.dart';

/// Maps a BaantLo category id or name to a crisp Material icon for map pins
/// and category badges.
IconData categoryIconFor(String category) {
  final normalized = category.trim().toLowerCase();

  if (normalized.contains('tool') ||
      normalized.contains('drill') ||
      normalized.contains('hardware') ||
      normalized.contains('power')) {
    return Icons.handyman_rounded;
  }
  if (normalized.contains('car') ||
      normalized.contains('bike') ||
      normalized.contains('vehicle') ||
      normalized.contains('auto')) {
    return Icons.directions_car_rounded;
  }
  if (normalized.contains('camera') ||
      normalized.contains('dslr') ||
      normalized.contains('photo') ||
      normalized == 'devices') {
    return Icons.photo_camera_rounded;
  }
  if (normalized.contains('electronic') ||
      normalized.contains('gadget') ||
      normalized.contains('laptop') ||
      normalized.contains('tech')) {
    return Icons.devices_rounded;
  }
  if (normalized.contains('speaker') ||
      normalized.contains('audio') ||
      normalized.contains('projector') ||
      normalized.contains('sound') ||
      normalized.contains('music')) {
    return Icons.speaker_rounded;
  }
  if (normalized.contains('camp') ||
      normalized.contains('tent') ||
      normalized.contains('outdoor') ||
      normalized.contains('hiking')) {
    return Icons.festival_rounded;
  }
  if (normalized.contains('sport') ||
      normalized.contains('fitness') ||
      normalized.contains('gym') ||
      normalized.contains('cricket')) {
    return Icons.sports_soccer_rounded;
  }
  if (normalized.contains('ladder') ||
      normalized.contains('home') ||
      normalized.contains('furniture')) {
    return Icons.home_repair_service_rounded;
  }

  return Icons.inventory_2_rounded;
}

/// Prefer an item's subject over the broader category for pins and placeholders.
IconData listingIconFor(String title, String category) {
  final words = title.toLowerCase().split(RegExp(r'[^a-z0-9]+')).toSet();
  if (words.contains('gopro')) return Icons.videocam_rounded;
  if (words.contains('headphones')) return Icons.headphones_rounded;
  if (words.contains('projector')) return Icons.slideshow_rounded;
  if (words.contains('cleaner')) return Icons.cleaning_services_rounded;
  if (words.contains('washer')) return Icons.local_car_wash_rounded;
  if (words.contains('ladder')) return Icons.stairs_rounded;
  if (words.contains('sketch')) return Icons.brush_rounded;
  if (words.contains('bicycle') || (words.contains('bike') && (words.contains('mountain') || category == 'camping'))) {
    return Icons.pedal_bike_rounded;
  }
  if (words.contains('motorcycle') || words.contains('motorbike') || (category == 'cars' && words.contains('bike'))) {
    return Icons.two_wheeler_rounded;
  }
  return categoryIconFor(category);
}
