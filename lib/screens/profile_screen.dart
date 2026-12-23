import 'package:flutter/material.dart';
import '../widgets/load_error.dart';
import '../data/app_state.dart';
import '../models/rental_models.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/listing_icons.dart';
import '../widgets/listing_image.dart';

class ProfileScreen extends StatelessWidget {
  final BaantLoState appState;
  final ValueChanged<String> onShowToast;

  const ProfileScreen({
    super.key,
    required this.appState,
    required this.onShowToast,
  });

  Future<void> _showEditProfileDialog(
    BuildContext context,
    UserProfile? profile,
  ) async {
    final nameCtrl = TextEditingController(text: profile?.fullName ?? '');
    final phoneCtrl = TextEditingController(text: profile?.phone ?? '');
    final sectorCtrl =
        TextEditingController(text: profile?.sector ?? 'F-9, Islamabad');
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            'Edit Profile',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone / WhatsApp',
                  hintText: '+92 300 1234567',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sectorCtrl,
                decoration: const InputDecoration(labelText: 'Location / Sector'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (nameCtrl.text.trim().isEmpty) return;
                      setDialogState(() => saving = true);
                      try {
                        await appState.updateProfile(
                          fullName: nameCtrl.text,
                          phone: phoneCtrl.text,
                          sector: sectorCtrl.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        onShowToast('Profile updated!');
                      } catch (e) {
                        setDialogState(() => saving = false);
                        onShowToast(SupabaseService.formatError(e));
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndUploadAvatar(UserProfile? profile) async {
    try {
      final file = await StorageService().pickSingleImage();
      if (file == null) return;
      await appState.updateProfile(
        fullName: profile?.fullName ?? 'BaantLo User',
        phone: profile?.phone ?? '',
        sector: profile?.sector,
        avatarFile: file,
      );
      onShowToast('Profile photo updated!');
    } catch (e) {
      onShowToast(SupabaseService.formatError(e));
    }
  }

  Future<void> _updateBookingStatus(String bookingId, String status) async {
    try {
      await appState.updateBookingStatus(bookingId: bookingId, status: status);
      onShowToast('Booking marked as $status.');
    } catch (e) {
      onShowToast(SupabaseService.formatError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = appState.currentProfile;
    final myListings = appState.myListings;
    final myBookings = appState.myBookings;
    final incomingRequests = appState.incomingRequests;
    final tab = appState.profileTab;
    final showingListings = tab == ProfileTab.listings;
    final listingUnavailable = appState.isLoadingListings || appState.listingsError != null;
    final bookingUnavailable = appState.isLoadingBookings || appState.bookingsError != null;

    final pendingRequestsCount =
        incomingRequests.where((b) => b.status == 'pending').length;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 36),
      child: Column(
        children: [
          // Profile Header Card (#173F35)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryOpacity(0.20),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _pickAndUploadAvatar(profile),
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        clipBehavior: Clip.antiAlias,
                        alignment: Alignment.center,
                        child: profile?.avatarUrl != null &&
                                profile!.avatarUrl!.isNotEmpty
                            ? Image.network(
                                profile.avatarUrl!,
                                width: 56,
                                height: 56,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Text(
                                  profile.initials,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              )
                            : Text(
                                profile?.initials ?? 'B',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile?.fullName ?? 'BaantLo Member',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Fraunces',
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: AppColors.cream,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 14, color: AppColors.cream),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  profile?.sector ?? 'Islamabad',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: AppColors.cream),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.star_rounded, size: 15, color: AppColors.accent),
                              Text(
                                (profile?.rating ?? 5.0).toStringAsFixed(1),
                                style: const TextStyle(fontSize: 12, color: AppColors.cream),
                              ),
                            ],
                          ),
                          if (profile != null && profile.phone.isNotEmpty)
                            Text(
                              profile.phone,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit Profile',
                      onPressed: () => _showEditProfileDialog(context, profile),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.accent,
                        size: 20,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Log Out',
                      onPressed: appState.signOut,
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _StatBox(
                      value: listingUnavailable ? '–' : '${myListings.length}',
                      label: 'Items Listed',
                    ),
                    const SizedBox(width: 8),
                    _StatBox(
                      value: bookingUnavailable ? '–' : '${myBookings.length}',
                      label: 'My Bookings',
                    ),
                    const SizedBox(width: 8),
                    _StatBox(
                      value: bookingUnavailable ? '–' : '$pendingRequestsCount',
                      label: 'Pending Req.',
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Switchable Tabs
          if (appState.profileError != null)
            LoadError(subject: 'profile', retry: appState.loadProfile),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SegmentBtn(
                          label: 'My Listings',
                          selected: tab == ProfileTab.listings,
                          onTap: () =>
                              appState.setProfileTab(ProfileTab.listings),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _SegmentBtn(
                          label: 'My Rentals',
                          selected: tab == ProfileTab.rentals,
                          onTap: () =>
                              appState.setProfileTab(ProfileTab.rentals),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _SegmentBtn(
                          label: 'Requests',
                          selected: tab == ProfileTab.requests,
                          onTap: () =>
                              appState.setProfileTab(ProfileTab.requests),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (showingListings ? appState.isLoadingListings : appState.isLoadingBookings)
                  const Center(child: CircularProgressIndicator())
                else if (showingListings ? appState.listingsError != null : appState.bookingsError != null)
                  LoadError(
                    subject: showingListings ? 'listings' : 'bookings',
                    retry: showingListings ? appState.loadMyListings : appState.loadBookings,
                  )
                else if (tab == ProfileTab.listings) ...[
                  if (myListings.isEmpty)
                    _EmptyTabMessage("You haven't listed any items yet.")
                  else
                    ...myListings.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: () => appState.openItemDetail(
                              item.id,
                              fromScreen: AppScreen.profile,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(12),
                                      border:
                                          Border.all(color: AppColors.border),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    alignment: Alignment.center,
                                    child: ListingImage(
                                      source: item.primaryImageUrl,
                                      fallbackIcon: listingIconFor(
                                        item.title,
                                        item.category,
                                      ),
                                      fallbackEmoji: item.emoji,
                                      iconSize: 26,
                                      width: 56,
                                      height: 56,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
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
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        Text(
                                          item.sector,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color:
                                                AppColors.primaryOpacity(0.60),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${formatPKR(item.price)}/${item.priceUnit}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.secondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.isAvailable
                                          ? AppColors.secondaryOpacity(0.15)
                                          : AppColors.border,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      item.isAvailable ? 'Active' : 'Paused',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: item.isAvailable
                                            ? AppColors.secondary
                                            : AppColors.primaryOpacity(0.6),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ] else if (tab == ProfileTab.rentals) ...[
                  if (myBookings.isEmpty)
                    _EmptyTabMessage('No rental bookings yet.')
                  else
                    ...myBookings.map(
                      (b) => _BookingCard(
                        booking: b,
                        subtitle:
                            'Owner: ${b.ownerName} • ${formatDateShort(b.startDate)}–${formatDateShort(b.endDate)}',
                        actions: (b.status == 'pending' ||
                                b.status == 'accepted')
                            ? [
                                TextButton(
                                  onPressed: () =>
                                      _updateBookingStatus(b.id, 'cancelled'),
                                  child: const Text(
                                    'Cancel',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFB3261E),
                                    ),
                                  ),
                                ),
                              ]
                            : const [],
                      ),
                    ),
                ] else ...[
                  if (incomingRequests.isEmpty)
                    _EmptyTabMessage('No incoming booking requests yet.')
                  else
                    ...incomingRequests.map(
                      (b) => _BookingCard(
                        booking: b,
                        subtitle:
                            'Renter: ${b.renterName} • ${formatDateShort(b.startDate)}–${formatDateShort(b.endDate)}',
                        actions: b.status == 'pending'
                            ? [
                                TextButton(
                                  onPressed: () =>
                                      _updateBookingStatus(b.id, 'rejected'),
                                  child: const Text(
                                    'Reject',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFB3261E),
                                    ),
                                  ),
                                ),
                                ElevatedButton(
                                  onPressed: () =>
                                      _updateBookingStatus(b.id, 'accepted'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.secondary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                  ),
                                  child: const Text(
                                    'Accept',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                              ]
                            : b.status == 'accepted'
                                ? [
                                    TextButton(
                                      onPressed: () => _updateBookingStatus(
                                        b.id,
                                        'completed',
                                      ),
                                      child: const Text(
                                        'Mark Completed',
                                        style: TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ]
                                : const [],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTabMessage extends StatelessWidget {
  final String text;
  const _EmptyTabMessage(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: AppColors.primaryOpacity(0.60),
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingRecord booking;
  final String subtitle;
  final List<Widget> actions;

  const _BookingCard({
    required this.booking,
    required this.subtitle,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: ListingImage(
                    source: booking.primaryImageUrl,
                    fallbackIcon: listingIconFor(
                      booking.itemTitle,
                      booking.itemCategory,
                    ),
                    fallbackEmoji: booking.itemEmoji,
                    iconSize: 24,
                    width: 52,
                    height: 52,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.itemTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primaryOpacity(0.60),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatPKR(booking.totalPrice)} (${booking.days}d)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentOpacity(0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    booking.status.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;

  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primaryOpacity(0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: selected
                ? AppColors.primary
                : AppColors.primaryOpacity(0.65),
          ),
        ),
      ),
    );
  }
}
