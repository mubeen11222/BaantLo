import 'package:flutter/material.dart';

import '../models/rental_models.dart';
import '../theme/app_theme.dart';
import 'listing_image.dart';

class RentalItemCard extends StatelessWidget {
  final RentalItem item;
  final double distanceKm;
  final VoidCallback onTap;

  const RentalItemCard({
    super.key,
    required this.item,
    required this.distanceKm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final src = item.imageUrls.firstOrNull;
    final backdrop = item.category == 'tools' ? AppColors.sand : AppColors.mist;
    final cutout =
        src == 'assets/drill.jpeg' ||
        src == 'assets/dig.jpg' ||
        src == 'assets/headphones.jpg';
    final image = ListingImage(
      source: src,
      fallbackEmoji: item.emoji,
      emojiSize: 40,
      fit: cutout ? BoxFit.contain : BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
    );
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ColoredBox(
                  color: backdrop,
                  child: SizedBox.expand(
                    child: cutout
                        ? Padding(
                            padding: const EdgeInsets.all(15),
                            child: ColorFiltered(
                              colorFilter: ColorFilter.mode(
                                backdrop,
                                BlendMode.multiply,
                              ),
                              child: image,
                            ),
                          )
                        : image,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                letterSpacing: -.35,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "${item.sector.split(',').first} · ${distanceKm.toStringAsFixed(1)} km away",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                height: 1.2,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  text: formatPKR(item.price),
                  children: [
                    TextSpan(
                      text: ' / ${item.priceUnit}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                        color: AppColors.muted,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.2,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyItemsCard extends StatelessWidget {
  const EmptyItemsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 32, horizontal: 12),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 36, color: AppColors.muted),
          SizedBox(height: 10),
          Text(
            'No matching items found',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6),
          Text(
            'Try another area, category or search term.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
