import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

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
    return Icons.stairs_rounded;
  }

  return Icons.inventory_2_rounded;
}

/// Interactive circular category icon marker used on BaantLo's map.
///
/// - Unselected: `#173F35` (Primary) background with `#F4F5EF` (Background) icon.
/// - Selected: scaled ~1.2x with `#F2B66D` (Accent) background and `#173F35` icon.
class MapItemPin extends StatelessWidget {
  final String category;
  final bool isSelected;
  final VoidCallback onTap;
  final String? semanticLabel;

  const MapItemPin({
    super.key,
    required this.category,
    required this.isSelected,
    required this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final backgroundColor =
        isSelected ? AppColors.accent : AppColors.primary;
    final iconColor =
        isSelected ? AppColors.primary : AppColors.background;
    final borderColor =
        isSelected ? AppColors.primary : AppColors.background;

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticLabel ?? '$category rental pin',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Center(
            child: AnimatedScale(
              scale: isSelected ? 1.2 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: borderColor,
                    width: isSelected ? 2.2 : 1.8,
                  ),
                  boxShadow: [
                    if (isSelected)
                      BoxShadow(
                        color: AppColors.accentOpacity(0.45),
                        blurRadius: 0,
                        spreadRadius: 3.5,
                      ),
                    BoxShadow(
                      color: AppColors.primaryOpacity(isSelected ? 0.30 : 0.24),
                      blurRadius: isSelected ? 10 : 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  categoryIconFor(category),
                  size: 20,
                  color: iconColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
