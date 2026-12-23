import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

import 'listing_icons.dart';

/// Interactive circular category icon marker used on BaantLo's map.
///
/// - Unselected: `#173F35` (Primary) background with `#F4F5EF` (Background) icon.
/// - Selected: scaled ~1.2x with `#F2B66D` (Accent) background and `#173F35` icon.
class MapItemPin extends StatelessWidget {
  final String category;
  final String title;
  final bool isSelected;
  final VoidCallback onTap;
  final String? semanticLabel;

  const MapItemPin({
    super.key,
    required this.category,
    this.title = '',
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
                  listingIconFor(title, category),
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
