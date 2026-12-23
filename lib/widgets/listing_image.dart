import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Displays either a network image (`http`/`https`) or a bundled Flutter asset
/// (`assets/...`). When offline or if an image fails to load, it renders a
/// lightweight Material placeholder icon/emoji without caching image bytes.
class ListingImage extends StatelessWidget {
  final String? source;
  final String fallbackEmoji;
  final IconData? fallbackIcon;
  final double emojiSize;
  final double? iconSize;
  final Color? iconColor;
  final BoxFit fit;
  final double? width;
  final double? height;

  const ListingImage({
    super.key,
    required this.source,
    this.fallbackEmoji = '📦',
    this.fallbackIcon,
    this.emojiSize = 32,
    this.iconSize,
    this.iconColor,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  Widget _fallback() {
    if (fallbackIcon != null) {
      return Center(
        child: Icon(
          fallbackIcon,
          size: iconSize ?? emojiSize,
          color: iconColor ?? AppColors.primaryOpacity(0.55),
        ),
      );
    }
    return Center(
      child: Text(
        fallbackEmoji,
        style: TextStyle(fontSize: emojiSize),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final src = source?.trim() ?? '';
    if (src.isEmpty) return _fallback();

    if (src.startsWith('assets/')) {
      return Image.asset(
        src,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    if (!src.startsWith('http://') && !src.startsWith('https://')) {
      return _fallback();
    }

    return Image.network(
      src,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }
}
