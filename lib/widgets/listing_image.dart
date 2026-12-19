import 'package:flutter/material.dart';

/// Displays either a network image (`http`/`https`) or a bundled Flutter asset
/// (`assets/...`), falling back to the listing's [emoji] when missing/broken.
class ListingImage extends StatelessWidget {
  final String? source;
  final String fallbackEmoji;
  final double emojiSize;
  final BoxFit fit;
  final double? width;
  final double? height;

  const ListingImage({
    super.key,
    required this.source,
    required this.fallbackEmoji,
    this.emojiSize = 32,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  Widget _fallback() => Center(
        child: Text(
          fallbackEmoji,
          style: TextStyle(fontSize: emojiSize),
        ),
      );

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

    return Image.network(
      src,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }
}
