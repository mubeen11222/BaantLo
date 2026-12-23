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

              // Upload from Gallery / Camera actions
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

    return RefreshIndicator(
      onRefresh: _refreshProfileSection,
      color: AppColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          children: [
            // Profile Header Card with Margalla backdrop
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(26),
              ),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryOpacity(0.20),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 92,
                      child: Opacity(
                        opacity: 0.32,
                        child: MargallaSkyline(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 16, 22),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              UserAvatar(
                                avatarUrl: profile?.avatarUrl,
                                previewBytes: _pendingAvatarBytes,
                                initials: profile?.initials ?? 'B',
                                size: 64,
                                borderRadius: 18,
                                isUploading: _isUploadingAvatar,
                                showEditBadge: true,
                                onTap: () => _showAvatarSheet(profile),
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
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on_outlined,
                                          size: 14,
                                          color: AppColors.cream,
                                        ),
                                        const SizedBox(width: 3),
                                        Flexible(
                                          child: Text(
                                            profile?.sector ?? 'Islamabad',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.cream,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.star_rounded,
                                          size: 15,
                                          color: AppColors.accent,
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          (profile?.rating ?? 5.0)
                                              .toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.cream,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    if (profile != null &&
                                        profile.phone.isNotEmpty)
                                      Text(
                                        profile.phone,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.white
                                              .withValues(alpha: 0.72),
                                        ),
                                      )
                                    else
                                      GestureDetector(
                                        onTap: () =>
                                            _showEditProfileDialog(profile),
                                        child: Text(
                                          '+ Add WhatsApp number',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.accent
                                                .withValues(alpha: 0.9),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit Profile',
                                onPressed: () =>
                                    _showEditProfileDialog(profile),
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
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              _StatBox(
                                value: listingUnavailable
                                    ? '–'
                                    : '${myListings.length}',
                                label: 'Items Listed',
                                selected: tab == ProfileTab.listings,
                                onTap: () =>
                                    appState.setProfileTab(ProfileTab.listings),
                              ),
                              const SizedBox(width: 8),
                              _StatBox(
                                value: bookingUnavailable
                                    ? '–'
                                    : '${myBookings.length}',
                                label: 'My Bookings',
                                selected: tab == ProfileTab.rentals,
                                onTap: () =>
                                    appState.setProfileTab(ProfileTab.rentals),
                              ),
                              const SizedBox(width: 8),
                              _StatBox(
                                value: bookingUnavailable
                                    ? '–'
                                    : '$pendingRequestsCount',
                                label: 'Pending Req.',
                                selected: tab == ProfileTab.requests,
                                highlight: pendingRequestsCount > 0,
                                onTap: () =>
                                    appState.setProfileTab(ProfileTab.requests),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                      padding: EdgeInsets.symmetric(vertical: 28),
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
                        actionLabel: 'List an Item',
                        onAction: () => appState.navigateTab(AppTab.add),
                      )
                    else
                      ...myListings.map(
                        (item) => _MyListingRow(
                          item: item,
                          onOpen: () => appState.openItemDetail(
                            item.id,
                            fromScreen: AppScreen.profile,
                          ),
                          onEdit: () => appState.startEditListing(item),
                        ),
                      ),
                  ] else if (tab == ProfileTab.rentals) ...[
                    if (myBookings.isEmpty)
                      const _EmptyTabMessage('No rental bookings yet.')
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
          ],
        ),
      ),
    );
  }
}

class _MyListingRow extends StatelessWidget {
  final RentalItem item;
  final VoidCallback onOpen;
  final VoidCallback onEdit;

  const _MyListingRow({
    required this.item,
    required this.onOpen,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onOpen,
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
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: ListingImage(
                    source: item.primaryImageUrl,
                    fallbackIcon: listingIconFor(item.title, item.category),
                    fallbackEmoji: item.emoji,
                    iconSize: 26,
                    width: 56,
                    height: 56,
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
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        item.sector,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primaryOpacity(0.60),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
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
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: onEdit,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 13,
                              color: AppColors.primaryOpacity(0.7),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryOpacity(0.75),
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

class _EmptyTabMessage extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyTabMessage(
    this.text, {
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.primaryOpacity(0.60),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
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

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  final bool selected;
  final bool highlight;
  final VoidCallback onTap;

  const _StatBox({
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
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: selected ? 0.16 : 0.09),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected || highlight
                    ? AppColors.accent.withValues(alpha: 0.65)
                    : Colors.white.withValues(alpha: 0.12),
              ),
            ),
            child: Column(
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.80),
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
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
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
                  fontSize: 11,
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
