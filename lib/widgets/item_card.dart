import 'package:flutter/material.dart';

import '../models/rental_models.dart';
import '../theme/app_theme.dart';
import 'listing_icons.dart';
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
    final src = item.primaryImageUrl;
    final backdrop = item.category == 'tools' ? AppColors.sand : AppColors.mist;
    final image = ListingImage(
      source: src,
      fallbackIcon: listingIconFor(item.title, item.category),
      fallbackEmoji: item.emoji,
      iconSize: 38,
      fit: BoxFit.cover,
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
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      image,
                      if (item.usesReferencePhoto)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryOpacity(0.76),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Sample photo',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.cream,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ),
                        ),
                      if (item.isPendingSync)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: item.syncStatus == 'conflict' ||
                                      item.syncStatus == 'failed'
                                  ? const Color(0xFF8C2620)
                                  : AppColors.accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  item.syncStatus == 'conflict' ||
                                          item.syncStatus == 'failed'
                                      ? Icons.sync_problem_rounded
                                      : Icons.cloud_upload_outlined,
                                  size: 10,
                                  color: item.syncStatus == 'conflict' ||
                                          item.syncStatus == 'failed'
                                      ? Colors.white
                                      : AppColors.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  item.syncStatus == 'conflict'
                                      ? 'Conflict'
                                      : item.syncStatus == 'failed'
                                          ? 'Retry'
                                          : 'Pending',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: item.syncStatus == 'conflict' ||
                                            item.syncStatus == 'failed'
                                        ? Colors.white
                                        : AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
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
