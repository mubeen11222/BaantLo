import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../data/app_state.dart';
import '../data/location_coordinates.dart';
import '../models/rental_models.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/listing_icons.dart';
import '../widgets/listing_image.dart';
import '../widgets/public_profile_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/user_avatar.dart';
import '../widgets/whatsapp_sheet.dart';

class ItemDetailScreen extends StatefulWidget {
  final BaantLoState appState;
  final ValueChanged<WhatsAppSheetData> onOpenWhatsApp;
  final ValueChanged<String> onShowToast;
  final VoidCallback onRequireAuth;

  const ItemDetailScreen({
    super.key,
    required this.appState,
    required this.onOpenWhatsApp,
    required this.onShowToast,
    required this.onRequireAuth,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late DateTime _startDate;
  late DateTime _endDate;
  bool _isBooking = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
    _endDate = _startDate.add(const Duration(days: 1));
  }

  int get _selectedDays => _endDate.difference(_startDate).inDays + 1;

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final range = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (range != null && mounted) {
      setState(() {
        _startDate = range.start;
        _endDate = range.end;
      });
    }
  }

  Future<void> _requestBooking(RentalItem item) async {
    if (!widget.appState.isAuthenticated) {
      widget.onRequireAuth();
      return;
    }
    setState(() => _isBooking = true);
    try {
      await widget.appState.createBooking(
        item: item,
        startDate: _startDate,
        endDate: _endDate,
      );
      if (!mounted) return;
      widget.onShowToast('Booking request sent for ${item.title}!');
    } catch (e) {
      if (!mounted) return;
      widget.onShowToast(SupabaseService.formatError(e));
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  Future<void> _confirmDelete(RentalItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove listing?'),
        content: Text('Remove "${item.title}"? Listings with past rentals or chats will be archived. Listings without history will be deleted. Resolve active bookings first.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB3261E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isDeleting = true);
    try {
      final result = await widget.appState.deleteListing(item.id);
      if (!mounted) return;
      final message = switch (result) {
        'archived' => 'Listing archived.',
        'deleted_offline' => 'Offline draft deleted.',
        'queued_offline' => 'Listing removed offline. Will sync when online.',
        _ => 'Listing deleted.',
      };
      widget.onShowToast(message);
    } catch (e) {
      if (!mounted) return;
      widget.onShowToast(SupabaseService.formatError(e));
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _startChat(RentalItem item) async {
    if (!widget.appState.isAuthenticated) {
      widget.onRequireAuth();
      return;
    }
    try {
      await widget.appState.startChatWithItem(item);
    } catch (e) {
      if (!mounted) return;
      widget.onShowToast(SupabaseService.formatError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.appState.selectedItemOrNull;
    if (item == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Item not found.'),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: widget.appState.goBack,
              child: const Text('Go Back'),
            ),
          ],
        ),
      );
    }

    final cat = widget.appState.getCategoryMeta(item.category);
    final displayImages = item.displayImageUrls;
    final itemIcon = listingIconFor(item.title, item.category);
    final total = item.price * _selectedDays;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: ResponsiveContent(
              maxWidth: 1080,
              child: Column(
              children: [
                // Visual Showcase Header
                Container(
                  height: 238,
                  width: double.infinity,
                  color: AppColors.primary,
                  child: Stack(
                    children: [
                      if (displayImages.isNotEmpty)
                        PageView.builder(
                          itemCount: displayImages.length,
                          itemBuilder: (_, idx) => ListingImage(
                            source: displayImages[idx],
                            fallbackIcon: itemIcon,
                            fallbackEmoji: item.emoji,
                            iconSize: 52,
                            iconColor: AppColors.cream,
                            width: double.infinity,
                          ),
                        )
                      else
                        Center(
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.15),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              itemIcon,
                              size: 46,
                              color: AppColors.cream,
                            ),
                          ),
                        ),
                      if (item.usesReferencePhoto)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: GestureDetector(
                            onTap: item.referencePhotoCredit == null
                                ? null
                                : () {
                                    final credit = item.referencePhotoCredit!;
                                    showDialog<void>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text(
                                          'Reference photo credit',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        content: Text(
                                          'This is a curated reference photo shown because the owner has not uploaded their own photo yet.\n\n${credit.attribution}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text('Close'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryOpacity(0.80),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Sample photo',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.cream,
                                    ),
                                  ),
                                  if (item.referencePhotoCredit != null) ...[
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.info_outline_rounded,
                                      size: 12,
                                      color: AppColors.cream,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 3,
                          child: InkWell(
                            onTap: widget.appState.goBack,
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(
                                Icons.arrow_back_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 12,
                        left: 12,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                cat.name,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                item.condition,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Title & Rate
                      _SectionCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontSize: 21,
                                      letterSpacing: -0.6,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentOpacity(0.35),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.star_rounded, size: 16, color: AppColors.primary),
                                      const SizedBox(width: 3),
                                      Text(
                                        item.rating.toStringAsFixed(1),
                                        semanticsLabel: 'Rated ${item.rating.toStringAsFixed(1)} out of 5',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, size: 15, color: AppColors.muted),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    '${item.sector} • ${widget.appState.distanceKm(item).toStringAsFixed(1)} km away',
                                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  formatPKR(item.price),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '/ ${item.priceUnit}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.primaryOpacity(0.55),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Rental Date Picker & Request Booking (only if not owner)
                      if (!item.isMine) ...[
                        _SectionCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Select Rental Dates',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${formatDateShort(_startDate)} → ${formatDateShort(_endDate)} ($_selectedDays ${_selectedDays == 1 ? 'day' : 'days'})',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.primaryOpacity(0.65),
                                        ),
                                      ),
                                    ],
                                  ),
                                  OutlinedButton(
                                    onPressed: _pickDates,
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      minimumSize: Size.zero,
                                    ),
                                    child: const Text(
                                      'Change Dates',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  RichText(
                                    text: TextSpan(
                                      style: TextStyle(
                                        fontFamily: 'DM Sans',
                                        fontSize: 12,
                                        color: AppColors.primaryOpacity(0.75),
                                      ),
                                      children: [
                                        const TextSpan(text: 'Est. Total: '),
                                        TextSpan(
                                          text: formatPKR(total),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.secondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: _isBooking
                                        ? null
                                        : () => _requestBooking(item),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.accent,
                                      foregroundColor: AppColors.primary,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _isBooking
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.primary,
                                            ),
                                          )
                                        : const Text(
                                            'Request Booking',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Description
                      _SectionCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'DESCRIPTION',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.description,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                color: AppColors.primaryOpacity(0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Pickup Location Mini-Map
                      _SectionCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'PICKUP LOCATION',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    widget.appState.selectMapPin(item.id);
                                    widget.appState.navigateTab(AppTab.map);
                                  },
                                  child: const Text(
                                    'Open Map →',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                height: 132,
                                width: double.infinity,
                                child: GestureDetector(
                                  onTap: () {
                                    widget.appState.selectMapPin(item.id);
                                    widget.appState.navigateTab(AppTab.map);
                                  },
                                  child: IgnorePointer(
                                    child: Builder(
                                      builder: (context) {
                                        final itemPt =
                                            widget.appState.itemPoint(item);
                                        return FlutterMap(
                                          key: ValueKey(
                                            '${item.id}_${itemPt.latitude.toStringAsFixed(4)}_${itemPt.longitude.toStringAsFixed(4)}',
                                          ),
                                          options: MapOptions(
                                            initialCenter: itemPt,
                                            initialZoom: 13.8,
                                          ),
                                          children: [
                                            TileLayer(
                                              urlTemplate:
                                                  LocationCoordinates.osmTileUrl,
                                              userAgentPackageName:
                                                  LocationCoordinates
                                                      .userAgentPackageName,
                                            ),
                                            MarkerLayer(
                                              markers: [
                                                Marker(
                                                  point: itemPt,
                                                  width: 40,
                                                  height: 40,
                                                  alignment:
                                                      Alignment.topCenter,
                                                  child: const Icon(
                                                    Icons.location_on_rounded,
                                                    size: 38,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Owner Card (clickable to view owner's public profile)
                      Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: item.ownerId.isEmpty
                              ? null
                              : () => showPublicProfileSheet(
                                    context,
                                    appState: widget.appState,
                                    userId: item.ownerId,
                                    fallbackName: item.owner,
                                    fallbackAvatarUrl: item.ownerAvatarUrl,
                                    fallbackSector: item.sector,
                                    fallbackRating: item.rating,
                                    fallbackPhone: item.whatsapp,
                                    contextItemTitle: item.title,
                                    onOpenItem: (otherItem) =>
                                        widget.appState.openItemDetail(
                                      otherItem.id,
                                      fromScreen: AppScreen.detail,
                                    ),
                                    onOpenWhatsApp: widget.onOpenWhatsApp,
                                    onShowToast: widget.onShowToast,
                                  ),
                          child: _SectionCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                UserAvatar(
                                  avatarUrl: item.ownerAvatarUrl,
                                  initials: item.ownerInitials,
                                  size: 42,
                                  borderRadius: 14,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Listed by',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                      Text(
                                        item.owner,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (item.ownerId.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(999),
                                      border:
                                          Border.all(color: AppColors.border),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Profile',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        SizedBox(width: 2),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 14,
                                          color: AppColors.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            ),
          ),
        ),

        // Sticky Bottom Action Bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: ResponsiveContent(
            maxWidth: 1080,
            child: item.isMine
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isDeleting
                            ? null
                            : () => _confirmDelete(item),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFB3261E),
                          side: const BorderSide(color: Color(0xFFF5C2C2)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label: const Text(
                          'Remove',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            widget.appState.startEditListing(item),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text(
                          'Edit Listing',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _startChat(item),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.forum_outlined, size: 16),
                        label: const Text(
                          'Chat in App',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: widget.appState.isAuthenticated && !hasWhatsAppNumber(item.whatsapp)
                            ? null : () => widget.onOpenWhatsApp(
                          WhatsAppSheetData(
                            owner: item.owner,
                            number: item.whatsapp,
                            itemTitle: item.title,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.chat_rounded, size: 16),
                        label: const Text(
                          'WhatsApp',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _SectionCard({required this.child, required this.padding});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
