import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AvatarPreset {
  final String id;
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  const AvatarPreset({
    required this.id,
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  String get storageValue => 'preset:$id';
}

/// Curated BaantLo avatar presets stored directly in `profiles.avatar_url`
/// using the `preset:<id>` scheme (no schema changes required).
class AvatarPresets {
  AvatarPresets._();

  static const List<AvatarPreset> all = [
    AvatarPreset(
      id: 'margalla',
      label: 'Hills',
      icon: Icons.terrain_rounded,
      backgroundColor: Color(0xFFE3EAE2),
      iconColor: AppColors.primary,
    ),
    AvatarPreset(
      id: 'maker',
      label: 'Maker',
      icon: Icons.handyman_rounded,
      backgroundColor: Color(0xFFFEF3C7),
      iconColor: Color(0xFF92400E),
    ),
    AvatarPreset(
      id: 'explorer',
      label: 'Explorer',
      icon: Icons.festival_rounded,
      backgroundColor: Color(0xFFD1FAE5),
      iconColor: Color(0xFF065F46),
    ),
    AvatarPreset(
      id: 'creator',
      label: 'Creator',
      icon: Icons.photo_camera_rounded,
      backgroundColor: Color(0xFFDBEAFE),
      iconColor: Color(0xFF1E40AF),
    ),
    AvatarPreset(
      id: 'rider',
      label: 'Rider',
      icon: Icons.two_wheeler_rounded,
      backgroundColor: Color(0xFFFFEDD5),
      iconColor: Color(0xFF9A3412),
    ),
    AvatarPreset(
      id: 'neighbor',
      label: 'Neighbor',
      icon: Icons.volunteer_activism_rounded,
      backgroundColor: Color(0xFFEDE9FE),
      iconColor: Color(0xFF5B21B6),
    ),
  ];

  static AvatarPreset? match(String? avatarUrl) {
    final trimmed = avatarUrl?.trim() ?? '';
    if (!trimmed.startsWith('preset:')) return null;
    final id = trimmed.substring('preset:'.length);
    for (final preset in all) {
      if (preset.id == id) return preset;
    }
    return null;
  }
}

/// Renders a user's profile avatar with support for:
/// 1. Instant local preview bytes while uploading (`previewBytes`)
/// 2. Uploaded photo URL (`avatarUrl` starting with `http`)
/// 3. Built-in illustrated preset (`preset:<id>`)
/// 4. Clean initials fallback
class UserAvatar extends StatelessWidget {
  final String? avatarUrl;
  final Uint8List? previewBytes;
  final String initials;
  final double size;
  final double borderRadius;
  final bool isUploading;
  final bool showEditBadge;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    required this.avatarUrl,
    required this.initials,
    this.previewBytes,
    this.size = 64,
    this.borderRadius = 18,
    this.isUploading = false,
    this.showEditBadge = false,
    this.onTap,
  });

  Widget _buildInitials() {
    return Container(
      color: AppColors.accent,
      alignment: Alignment.center,
      child: Text(
        initials.isEmpty ? 'B' : initials,
        style: TextStyle(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (previewBytes != null && previewBytes!.isNotEmpty) {
      return Image.memory(
        previewBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    }

    final preset = AvatarPresets.match(avatarUrl);
    if (preset != null) {
      return Container(
        color: preset.backgroundColor,
        alignment: Alignment.center,
        child: Icon(
          preset.icon,
          size: size * 0.5,
          color: preset.iconColor,
        ),
      );
    }

    final url = avatarUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      return Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: AppColors.accentOpacity(0.35),
            alignment: Alignment.center,
            child: SizedBox(
              width: size * 0.3,
              height: size * 0.3,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => _buildInitials(),
      );
    }

    return _buildInitials();
  }

  @override
  Widget build(BuildContext context) {
    final avatarBox = SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildContent(),
                if (isUploading)
                  Container(
                    color: AppColors.primaryOpacity(0.55),
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: size * 0.34,
                      height: size * 0.34,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.cream,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (showEditBadge && !isUploading)
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: 12,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );

    if (onTap == null) return avatarBox;

    return Semantics(
      button: true,
      label: 'Change profile picture',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: isUploading ? null : onTap,
          child: avatarBox,
        ),
      ),
    );
  }
}
