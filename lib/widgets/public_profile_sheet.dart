import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/app_state.dart';
import '../models/rental_models.dart';
import '../theme/app_theme.dart';
import 'listing_icons.dart';
import 'listing_image.dart';
import 'margalla_skyline.dart';
import 'user_avatar.dart';
import 'whatsapp_sheet.dart';

/// Opens a modal bottom sheet displaying another user's essential public info
/// (avatar, name, location, rating, member since, WhatsApp when signed in,
/// and their active rental listings).
Future<void> showPublicProfileSheet(
  BuildContext context, {
  required BaantLoState appState,
  required String userId,
  required String fallbackName,
  String? fallbackAvatarUrl,
  String? fallbackSector,
  double? fallbackRating,
  String? fallbackPhone,
  String? contextItemTitle,
  ValueChanged<RentalItem>? onOpenItem,
  ValueChanged<WhatsAppSheetData>? onOpenWhatsApp,
  ValueChanged<String>? onShowToast,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 460),
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (ctx) => _PublicProfileSheet(
      appState: appState,
      userId: userId,
      fallbackName: fallbackName,
      fallbackAvatarUrl: fallbackAvatarUrl,
      fallbackSector: fallbackSector,
      fallbackRating: fallbackRating,
      fallbackPhone: fallbackPhone,
      contextItemTitle: contextItemTitle,
      onOpenItem: onOpenItem,
      onOpenWhatsApp: onOpenWhatsApp,
      onShowToast: onShowToast,
    ),
  );
}

class _PublicProfileSheet extends StatefulWidget {
  final BaantLoState appState;
  final String userId;
  final String fallbackName;
  final String? fallbackAvatarUrl;
  final String? fallbackSector;
  final double? fallbackRating;
  final String? fallbackPhone;
  final String? contextItemTitle;
  final ValueChanged<RentalItem>? onOpenItem;
  final ValueChanged<WhatsAppSheetData>? onOpenWhatsApp;
  final ValueChanged<String>? onShowToast;

  const _PublicProfileSheet({
    required this.appState,
    required this.userId,
    required this.fallbackName,
    this.fallbackAvatarUrl,
    this.fallbackSector,
    this.fallbackRating,
    this.fallbackPhone,
    this.contextItemTitle,
    this.onOpenItem,
    this.onOpenWhatsApp,
    this.onShowToast,
  });

  @override
  State<_PublicProfileSheet> createState() => _PublicProfileSheetState();
}

class _PublicProfileSheetState extends State<_PublicProfileSheet> {
  UserProfile? _loadedProfile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final fetched = await widget.appState.fetchPublicProfile(widget.userId);
      if (mounted) {
        setState(() {
          _loadedProfile = fetched;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatMemberSince(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return 'Member since ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final p = _loadedProfile;
    final name = (p?.fullName.trim().isNotEmpty ?? false)
        ? p!.fullName
        : widget.fallbackName;
    final avatarUrl = (p?.avatarUrl?.trim().isNotEmpty ?? false)
        ? p!.avatarUrl
        : widget.fallbackAvatarUrl;
    final sector = (p?.sector.trim().isNotEmpty ?? false)
        ? p!.sector
        : (widget.fallbackSector?.trim().isNotEmpty ?? false)
            ? widget.fallbackSector!
            : 'Islamabad & RWP';
    final rating = p?.rating ?? widget.fallbackRating ?? 5.0;
    final phone = widget.appState.isAuthenticated
        ? ((p?.phone.trim().isNotEmpty ?? false)
            ? p!.phone
            : (widget.fallbackPhone ?? ''))
        : '';
    final createdAt = p?.createdAt;

    final initials = UserProfile(
      id: widget.userId,
      fullName: name,
      email: '',
      phone: '',
      sector: sector,
    ).initials;

    final activeListings =
        widget.appState.activeListingsForOwner(widget.userId);
    final isOwnProfile = widget.appState.currentUserId == widget.userId;
    final maxHeight = MediaQuery.of(context).size.height * 0.82;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Branded Margalla Header
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, Color(0xFF174F42)],
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: -10,
                    height: 118,
                    child: Opacity(
                      opacity: 0.34,
                      child: MargallaSkyline(),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            AppColors.primary.withValues(alpha: 0.78),
                            AppColors.primary.withValues(alpha: 0.25),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 16, 20),
                    child: Column(
                      children: [
                        // Drag handle + Close
                        Row(
                          children: [
                            const SizedBox(width: 32),
                            Expanded(
                              child: Center(
                                child: Container(
                                  width: 38,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.35),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close profile',
                              constraints: const BoxConstraints.tightFor(
                                width: 32,
                                height: 32,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: AppColors.cream,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            UserAvatar(
                              avatarUrl: avatarUrl,
                              initials: initials,
                              size: 64,
                              borderRadius: 18,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: 'Fraunces',
                                            fontSize: 22,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.cream,
                                            height: 1.1,
                                          ),
                                        ),
                                      ),
                                      if (isOwnProfile) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.accent,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: const Text(
                                            'YOU',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 13,
                                            color: AppColors.mosqueLight,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            sector,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.cream,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.accentOpacity(0.22),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.star_rounded,
                                              size: 13,
                                              color: AppColors.accent,
                                            ),
                                            const SizedBox(width: 2),
                                            Text(
                                              rating.toStringAsFixed(1),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.cream,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (createdAt != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatMemberSince(createdAt),
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: Colors.white
                                            .withValues(alpha: 0.72),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Body Content
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Essential Stats Row
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    '${activeListings.length}',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Active Ads',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: AppColors.border,
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    '★ ${rating.toStringAsFixed(1)}',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Rating',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: LinearProgressIndicator(
                          minHeight: 2,
                          color: AppColors.secondary,
                          backgroundColor: AppColors.border,
                        ),
                      ),

                    // Contact Info (signed-in users only)
                    if (hasWhatsAppNumber(phone)) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.secondaryOpacity(0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.call_outlined,
                                size: 18,
                                color: AppColors.secondary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Phone / WhatsApp',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  Text(
                                    phone,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Copy phone number',
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: phone),
                                );
                                widget.onShowToast?.call('Phone number copied!');
                              },
                              icon: const Icon(
                                Icons.copy_rounded,
                                size: 17,
                                color: AppColors.primary,
                              ),
                            ),
                            if (widget.onOpenWhatsApp != null && !isOwnProfile)
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  widget.onOpenWhatsApp!(
                                    WhatsAppSheetData(
                                      owner: name,
                                      number: phone,
                                      itemTitle: widget.contextItemTitle ??
                                          (activeListings.isNotEmpty
                                              ? activeListings.first.title
                                              : 'your BaantLo listing'),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.secondary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'WhatsApp',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],

                    // Active Listings Section
                    const SizedBox(height: 16),
                    Text(
                      'ACTIVE LISTINGS BY ${name.split(' ').first.toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (activeListings.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Text(
                          'No other active listings right now.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      )
                    else
                      ...activeListings.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                Navigator.pop(context);
                                if (widget.onOpenItem != null) {
                                  widget.onOpenItem!(item);
                                } else {
                                  widget.appState.openItemDetail(item.id);
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: AppColors.mist,
                                        borderRadius: BorderRadius.circular(10),
                                        border:
                                            Border.all(color: AppColors.border),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: ListingImage(
                                        source: item.primaryImageUrl,
                                        fallbackIcon: listingIconFor(
                                          item.title,
                                          item.category,
                                        ),
                                        fallbackEmoji: item.emoji,
                                        iconSize: 22,
                                        width: 48,
                                        height: 48,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          Text(
                                            '${formatPKR(item.price)}/${item.priceUnit} · ${item.sector.split(',').first}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.secondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: AppColors.muted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
