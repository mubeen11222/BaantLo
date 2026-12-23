import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/app_state.dart';
import '../models/rental_models.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/listing_icons.dart';
import '../widgets/listing_image.dart';
import '../widgets/load_error.dart';
import '../widgets/location_picker.dart';
import '../widgets/margalla_skyline.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/user_avatar.dart';

class ProfileScreen extends StatefulWidget {
  final BaantLoState appState;
  final ValueChanged<String> onShowToast;

  const ProfileScreen({
    super.key,
    required this.appState,
    required this.onShowToast,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final StorageService _storageService = StorageService();
  bool _isUploadingAvatar = false;
  Uint8List? _pendingAvatarBytes;
  final Set<String> _updatingBookingIds = {};

  BaantLoState get appState => widget.appState;

  Future<void> _refreshProfileSection() async {
    await Future.wait([
      appState.loadProfile(),
      appState.loadMyListings(),
      appState.loadBookings(),
    ]);
  }

  Future<void> _showAvatarSheet(UserProfile? profile) async {
    if (_isUploadingAvatar) return;

    final hasAvatar =
        profile?.avatarUrl != null && profile!.avatarUrl!.trim().isNotEmpty;

    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 460),
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Row(
                children: [
                  UserAvatar(
                    avatarUrl: profile?.avatarUrl,
                    initials: profile?.initials ?? 'B',
                    size: 46,
                    borderRadius: 14,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Profile Picture & Avatar',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          'Upload your own photo or pick an avatar badge',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.primaryOpacity(0.60),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx, 'upload_gallery'),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(kIsWeb ? 'Upload Photo' : 'Gallery'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  if (!kIsWeb) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(ctx, 'upload_camera'),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Camera'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.border),
                          backgroundColor: AppColors.background,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),

              Text(
                'OR PICK AN AVATAR',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.primaryOpacity(0.55),
                ),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: AvatarPresets.all.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.35,
                ),
                itemBuilder: (_, index) {
                  final preset = AvatarPresets.all[index];
                  final isSelected = profile?.avatarUrl == preset.storageValue;
                  return InkWell(
                    onTap: () => Navigator.pop(ctx, preset.storageValue),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      decoration: BoxDecoration(
                        color: preset.backgroundColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.border,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(preset.icon, size: 22, color: preset.iconColor),
                          const SizedBox(height: 4),
                          Text(
                            preset.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: preset.iconColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              if (hasAvatar) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () => Navigator.pop(ctx, 'clear_avatar'),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: Color(0xFFB3261E),
                    ),
                    label: const Text(
                      'Remove photo & use initials',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB3261E),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (action == null || !mounted) return;

    if (action == 'upload_gallery') {
      await _pickAndUploadAvatar(profile, source: ImageSource.gallery);
    } else if (action == 'upload_camera') {
      await _pickAndUploadAvatar(profile, source: ImageSource.camera);
    } else if (action == 'clear_avatar') {
      await _applyAvatarChange(profile, clearAvatar: true);
    } else if (action.startsWith('preset:')) {
      await _applyAvatarChange(profile, presetValue: action);
    }
  }

  Future<void> _pickAndUploadAvatar(
    UserProfile? profile, {
    required ImageSource source,
  }) async {
    try {
      final file = await _storageService.pickSingleImage(source: source);
      if (file == null || !mounted) return;

      final preview = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _isUploadingAvatar = true;
        _pendingAvatarBytes = preview;
      });

      await appState.updateProfile(
        fullName: profile?.fullName ?? 'BaantLo User',
        phone: profile?.phone ?? '',
        sector: profile?.sector,
        avatarFile: file,
      );
      if (!mounted) return;
      widget.onShowToast('Profile photo updated!');
    } catch (e) {
      if (!mounted) return;
      widget.onShowToast(SupabaseService.formatError(e));
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingAvatar = false;
          _pendingAvatarBytes = null;
        });
      }
    }
  }

  Future<void> _applyAvatarChange(
    UserProfile? profile, {
    String? presetValue,
    bool clearAvatar = false,
  }) async {
    setState(() => _isUploadingAvatar = true);
    try {
      await appState.updateProfile(
        fullName: profile?.fullName ?? 'BaantLo User',
        phone: profile?.phone ?? '',
        sector: profile?.sector,
        avatarUrl: presetValue,
        clearAvatar: clearAvatar,
      );
      if (!mounted) return;
      widget.onShowToast(
        clearAvatar ? 'Profile photo removed.' : 'Avatar updated!',
      );
    } catch (e) {
      if (!mounted) return;
      widget.onShowToast(SupabaseService.formatError(e));
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  Future<void> _showEditProfileDialog(UserProfile? profile) async {
    final nameCtrl = TextEditingController(text: profile?.fullName ?? '');
    final phoneCtrl = TextEditingController(text: profile?.phone ?? '');
    String selectedSector = (profile?.sector ?? 'F-9, Islamabad').trim();
    if (selectedSector.isEmpty) selectedSector = 'F-9, Islamabad';
    bool saving = false;
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Edit Profile',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      UserAvatar(
                        avatarUrl: appState.currentProfile?.avatarUrl,
                        initials: appState.currentProfile?.initials ?? 'B',
                        size: 62,
                        borderRadius: 18,
                        showEditBadge: true,
                        onTap: () async {
                          Navigator.pop(ctx);
                          await _showAvatarSheet(appState.currentProfile);
                        },
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tap photo to change avatar',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primaryOpacity(0.60),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (errorMsg != null) ...[
                  Text(
                    errorMsg!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB3261E),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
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
                const SizedBox(height: 12),
                const Text(
                  'Location / Sector',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 5),
                LocationPickerField(
                  value: selectedSector,
                  onTap: () async {
                    final picked = await showLocationPickerSheet(
                      ctx,
                      currentLocation: selectedSector,
                    );
                    if (picked != null && ctx.mounted) {
                      setDialogState(() => selectedSector = picked);
                    }
                  },
                ),
              ],
            ),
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
                      if (nameCtrl.text.trim().length < 2) {
                        setDialogState(
                          () => errorMsg = 'Please enter your full name.',
                        );
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        errorMsg = null;
                      });
                      try {
                        await appState.updateProfile(
                          fullName: nameCtrl.text,
                          phone: phoneCtrl.text,
                          sector: selectedSector,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        widget.onShowToast('Profile updated!');
                      } catch (e) {
                        setDialogState(() {
                          saving = false;
                          errorMsg = SupabaseService.formatError(e);
                        });
                        widget.onShowToast(SupabaseService.formatError(e));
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

    nameCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _updateBookingStatus(String bookingId, String status) async {
    if (_updatingBookingIds.contains(bookingId)) return;
    setState(() => _updatingBookingIds.add(bookingId));
    try {
      await appState.updateBookingStatus(bookingId: bookingId, status: status);
      if (!mounted) return;
      widget.onShowToast('Booking marked as $status.');
    } catch (e) {
      if (!mounted) return;
      widget.onShowToast(SupabaseService.formatError(e));
    } finally {
      if (mounted) {
        setState(() => _updatingBookingIds.remove(bookingId));
      }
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
    final listingUnavailable =
        appState.isLoadingListings || appState.listingsError != null;
    final bookingUnavailable =
        appState.isLoadingBookings || appState.bookingsError != null;

    final pendingRequestsCount =
        incomingRequests.where((b) => b.status == 'pending').length;

    // SizedBox.expand + CustomScrollView ensures the profile hero is always
    // anchored flush at the top (never vertically centered inside AnimatedSwitcher).
    return SizedBox.expand(
      child: RefreshIndicator(
        onRefresh: _refreshProfileSection,
        color: AppColors.primary,
        child: CustomScrollView(
          key: const PageStorageKey('profile_scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Signature BaantLo Hero Header + Blended Margalla Skyline + Overlapping Stats Card
            SliverToBoxAdapter(
              child: _ProfileHeroSection(
                profile: profile,
                pendingAvatarBytes: _pendingAvatarBytes,
                isUploadingAvatar: _isUploadingAvatar,
                listingsCountLabel:
                    listingUnavailable ? '–' : '${myListings.length}',
                bookingsCountLabel:
                    bookingUnavailable ? '–' : '${myBookings.length}',
                pendingCountLabel:
                    bookingUnavailable ? '–' : '$pendingRequestsCount',
                pendingCount: pendingRequestsCount,
                activeTab: tab,
                onTapAvatar: () => _showAvatarSheet(profile),
                onTapEditProfile: () => _showEditProfileDialog(profile),
                onTapLogout: appState.signOut,
                onSelectTab: appState.setProfileTab,
              ),
            ),

            if (appState.profileError != null)
              SliverToBoxAdapter(
                child: LoadError(
                  subject: 'profile',
                  retry: appState.loadProfile,
                ),
              ),

            // Segmented Switcher + Tab Content
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 44),
              sliver: SliverToBoxAdapter(
                child: ResponsiveContent(
                  maxWidth: ResponsiveBreakpoints.maxProfileWidth,
                  child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.sand,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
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
                              badgeCount: pendingRequestsCount,
                              selected: tab == ProfileTab.requests,
                              onTap: () =>
                                  appState.setProfileTab(ProfileTab.requests),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (showingListings
                        ? appState.isLoadingListings
                        : appState.isLoadingBookings)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (showingListings
                        ? appState.listingsError != null
                        : appState.bookingsError != null)
                      LoadError(
                        subject: showingListings ? 'listings' : 'bookings',
                        retry: showingListings
                            ? appState.loadMyListings
                            : appState.loadBookings,
                      )
                    else if (tab == ProfileTab.listings) ...[
                      if (myListings.isEmpty)
                        _EmptyTabMessage(
                          "You haven't listed any items yet.",
                          icon: Icons.inventory_2_outlined,
                          actionLabel: 'List an Item',
                          onAction: () => appState.navigateTab(AppTab.add),
                        )
                      else ...[
                        ...myListings.map(
                          (item) => _MyListingRow(
                            item: item,
                            activeRental: appState
                                .activeAcceptedBookingForItem(item.id),
                            onOpen: () => appState.openItemDetail(
                              item.id,
                              fromScreen: AppScreen.profile,
                            ),
                            onEdit: () => appState.startEditListing(item),
                          ),
                        ),
                        const SizedBox(height: 6),
                        _ListAnotherItemCard(
                          onTap: () => appState.navigateTab(AppTab.add),
                        ),
                      ],
                    ] else if (tab == ProfileTab.rentals) ...[
                      if (myBookings.isEmpty)
                        _EmptyTabMessage(
                          'No rental bookings yet.',
                          icon: Icons.calendar_today_outlined,
                          actionLabel: 'Explore Nearby Rentals',
                          onAction: () => appState.navigateTab(AppTab.home),
                        )
                      else
                        ...myBookings.map(
                          (b) => _BookingCard(
                            booking: b,
                            isUpdating: _updatingBookingIds.contains(b.id),
                            subtitle:
                                'Owner: ${b.ownerName} • ${formatDateShort(b.startDate)}–${formatDateShort(b.endDate)}',
                            actions: (b.status == 'pending' ||
                                    b.status == 'accepted')
                                ? [
                                    TextButton(
                                      onPressed: _updatingBookingIds
                                              .contains(b.id)
                                          ? null
                                          : () => _updateBookingStatus(
                                                b.id,
                                                'cancelled',
                                              ),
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
                        const _EmptyTabMessage(
                          'No incoming booking requests yet.',
                          icon: Icons.mark_email_unread_outlined,
                        )
                      else
                        ...incomingRequests.map(
                          (b) => _BookingCard(
                            booking: b,
                            isUpdating: _updatingBookingIds.contains(b.id),
                            subtitle:
                                'Renter: ${b.renterName} • ${formatDateShort(b.startDate)}–${formatDateShort(b.endDate)}',
                            actions: b.status == 'pending'
                                ? [
                                    TextButton(
                                      onPressed: _updatingBookingIds
                                              .contains(b.id)
                                          ? null
                                          : () => _updateBookingStatus(
                                                b.id,
                                                'rejected',
                                              ),
                                      child: const Text(
                                        'Reject',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFFB3261E),
                                        ),
                                      ),
                                    ),
                                    ElevatedButton(
                                      onPressed: _updatingBookingIds
                                              .contains(b.id)
                                          ? null
                                          : () => _updateBookingStatus(
                                                b.id,
                                                'accepted',
                                              ),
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
                                          onPressed: _updatingBookingIds
                                                  .contains(b.id)
                                              ? null
                                              : () => _updateBookingStatus(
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Editorial Margalla Profile Hero with BaantLo wordmark, blended skyline
/// artwork, user identity row, and an overlapping floating white stats bridge.
class _ProfileHeroSection extends StatelessWidget {
  final UserProfile? profile;
  final Uint8List? pendingAvatarBytes;
  final bool isUploadingAvatar;
  final String listingsCountLabel;
  final String bookingsCountLabel;
  final String pendingCountLabel;
  final int pendingCount;
  final ProfileTab activeTab;
  final VoidCallback onTapAvatar;
  final VoidCallback onTapEditProfile;
  final VoidCallback onTapLogout;
  final ValueChanged<ProfileTab> onSelectTab;

  const _ProfileHeroSection({
    required this.profile,
    required this.pendingAvatarBytes,
    required this.isUploadingAvatar,
    required this.listingsCountLabel,
    required this.bookingsCountLabel,
    required this.pendingCountLabel,
    required this.pendingCount,
    required this.activeTab,
    required this.onTapAvatar,
    required this.onTapEditProfile,
    required this.onTapLogout,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    const double heroHeight = 208;
    const double bridgeTop = 174;
    final phone = profile?.phone.trim() ?? '';

    return Stack(
      children: [
        // Dark-green illustrated Margalla hero canvas
        Container(
          height: heroHeight,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primary,
                Color(0xFF174F42),
              ],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Softly blended Margalla Hills & Faisal Mosque illustration
              const Positioned(
                left: 0,
                right: 0,
                bottom: -6,
                height: 152,
                child: Opacity(
                  opacity: 0.42,
                  child: MargallaSkyline(),
                ),
              ),
              // Subtle left-to-right readability scrim so user details stay crisp
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppColors.primary.withValues(alpha: 0.80),
                        AppColors.primary.withValues(alpha: 0.35),
                        AppColors.primary.withValues(alpha: 0.14),
                      ],
                    ),
                  ),
                ),
              ),
              // Subtle bottom fade into hero edge
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 54,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.primary.withValues(alpha: 0.0),
                        AppColors.primary.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                ),
              ),
              // Foreground content: BaantLo wordmark bar + User identity row
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 14, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Signature BaantLo Hero Heading + Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text.rich(
                                    TextSpan(
                                      text: 'Baant',
                                      children: [
                                        TextSpan(
                                          text: 'Lo',
                                          style: TextStyle(
                                            color: AppColors.accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                    style: TextStyle(
                                      color: AppColors.cream,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -1.1,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.14),
                                      ),
                                    ),
                                    child: const Text(
                                      'PROFILE',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                        color: AppColors.cream,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _HeroIconAction(
                          tooltip: 'Edit Profile',
                          icon: Icons.edit_outlined,
                          iconColor: AppColors.accent,
                          onPressed: onTapEditProfile,
                        ),
                        const SizedBox(width: 8),
                        _HeroIconAction(
                          tooltip: 'Log Out',
                          icon: Icons.logout_rounded,
                          iconColor: AppColors.cream,
                          onPressed: onTapLogout,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // User Avatar + Name + Location/Rating Pills
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        UserAvatar(
                          avatarUrl: profile?.avatarUrl,
                          previewBytes: pendingAvatarBytes,
                          initials: profile?.initials ?? 'B',
                          size: 66,
                          borderRadius: 19,
                          isUploading: isUploadingAvatar,
                          showEditBadge: true,
                          onTap: onTapAvatar,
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
                                  fontSize: 23,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.cream,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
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
                                      ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(maxWidth: 135),
                                        child: Text(
                                          profile?.sector ?? 'Islamabad',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.cream,
                                          ),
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
                                      color: AppColors.accentOpacity(0.20),
                                      borderRadius: BorderRadius.circular(999),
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
                                          (profile?.rating ?? 5.0)
                                              .toStringAsFixed(1),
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
                              const SizedBox(height: 4),
                              if (phone.isNotEmpty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.call_outlined,
                                      size: 11,
                                      color:
                                          Colors.white.withValues(alpha: 0.72),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        phone,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.white
                                              .withValues(alpha: 0.78),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              else
                                GestureDetector(
                                  onTap: onTapEditProfile,
                                  child: Text(
                                    '+ Add WhatsApp number',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accent
                                          .withValues(alpha: 0.95),
                                    ),
                                  ),
                                ),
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

        // Overlapping Floating White Stats Bridge Card
        Padding(
          padding: const EdgeInsets.fromLTRB(16, bridgeTop, 16, 2),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryOpacity(0.11),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _FloatingStatCell(
                    value: listingsCountLabel,
                    label: 'Items Listed',
                    selected: activeTab == ProfileTab.listings,
                    onTap: () => onSelectTab(ProfileTab.listings),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    indent: 14,
                    endIndent: 14,
                    color: AppColors.border,
                  ),
                  _FloatingStatCell(
                    value: bookingsCountLabel,
                    label: 'My Bookings',
                    selected: activeTab == ProfileTab.rentals,
                    onTap: () => onSelectTab(ProfileTab.rentals),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    indent: 14,
                    endIndent: 14,
                    color: AppColors.border,
                  ),
                  _FloatingStatCell(
                    value: pendingCountLabel,
                    label: 'Pending Req.',
                    selected: activeTab == ProfileTab.requests,
                    highlight: pendingCount > 0,
                    onTap: () => onSelectTab(ProfileTab.requests),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroIconAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onPressed;

  const _HeroIconAction({
    required this.tooltip,
    required this.icon,
    required this.iconColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.12),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 18, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _FloatingStatCell extends StatelessWidget {
  final String value;
  final String label;
  final bool selected;
  final bool highlight;
  final VoidCallback onTap;

  const _FloatingStatCell({
    required this.value,
    required this.label,
    required this.selected,
    this.highlight = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: highlight
                        ? AppColors.accentDark
                        : selected
                            ? AppColors.secondary
                            : AppColors.primary,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.primary : AppColors.muted,
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: selected ? 20 : 0,
                  height: 2.5,
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MyListingRow extends StatelessWidget {
  final RentalItem item;
  final BookingRecord? activeRental;
  final VoidCallback onOpen;
  final VoidCallback onEdit;

  const _MyListingRow({
    required this.item,
    this.activeRental,
    required this.onOpen,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final rental = activeRental;
    final isRented = rental != null;
    final badgeText = isRented
        ? 'Rented'
        : item.isAvailable
            ? 'Active'
            : 'Paused';
    final badgeBg = isRented
        ? AppColors.accentOpacity(0.38)
        : item.isAvailable
            ? AppColors.secondaryOpacity(0.14)
            : AppColors.border;
    final badgeFg = isRented
        ? AppColors.primary
        : item.isAvailable
            ? AppColors.secondary
            : AppColors.primaryOpacity(0.6);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isRented
                    ? AppColors.accent.withValues(alpha: 0.7)
                    : AppColors.border,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: AppColors.mist,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: ListingImage(
                    source: item.primaryImageUrl,
                    fallbackIcon: listingIconFor(item.title, item.category),
                    fallbackEmoji: item.emoji,
                    iconSize: 28,
                    width: 62,
                    height: 62,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.sector,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatPKR(item.price)}/${item.priceUnit}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.secondary,
                        ),
                      ),
                      if (isRented) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Rented to ${rental.renterName} · ${formatDateShort(rental.startDate)}–${formatDateShort(rental.endDate)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: badgeFg,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: onEdit,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 12,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ListAnotherItemCard extends StatelessWidget {
  final VoidCallback onTap;

  const _ListAnotherItemCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedCardPainter(
          color: AppColors.secondaryOpacity(0.35),
          radius: 18,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.mist.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.add_rounded,
                  size: 22,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Got more idle gear at home?',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      'List another item and earn daily in PKR',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppColors.secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedCardPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedCardPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    const dash = 6.0;
    const gap = 4.0;
    for (final PathMetric metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        final next = (d + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(d, next), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCardPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _EmptyTabMessage extends StatelessWidget {
  final String text;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyTabMessage(
    this.text, {
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          if (icon != null) ...[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.mist,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 24, color: AppColors.primary),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: Text(actionLabel!),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingRecord booking;
  final String subtitle;
  final List<Widget> actions;
  final bool isUpdating;

  const _BookingCard({
    required this.booking,
    required this.subtitle,
    required this.actions,
    this.isUpdating = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.mist,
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
                    width: 54,
                    height: 54,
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
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 3),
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
                children: isUpdating
                    ? const [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ]
                    : actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.label,
    required this.selected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primaryOpacity(0.08),
                    blurRadius: 5,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? AppColors.primary
                      : AppColors.primaryOpacity(0.65),
                ),
              ),
            ),
            if (badgeCount > 0) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
