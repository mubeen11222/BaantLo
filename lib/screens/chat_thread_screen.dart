import 'package:flutter/material.dart';
import '../data/app_state.dart';
import '../models/rental_models.dart';
import '../theme/app_theme.dart';
import '../widgets/listing_icons.dart';
import '../widgets/listing_image.dart';
import '../widgets/load_error.dart';
import '../widgets/public_profile_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/user_avatar.dart';
import '../widgets/whatsapp_sheet.dart';

class ChatThreadScreen extends StatefulWidget {
  final BaantLoState appState;
  final ValueChanged<WhatsAppSheetData> onOpenWhatsApp;
  final ValueChanged<String> onShowToast;

  const ChatThreadScreen({
    super.key,
    required this.appState,
    required this.onOpenWhatsApp,
    required this.onShowToast,
  });

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollToBottom();
  }

  @override
  void didUpdateWidget(covariant ChatThreadScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scrollToBottom();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    try {
      await widget.appState.sendChatMessage(text);
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        if (_messageController.text.isEmpty) _messageController.text = text;
        widget.onShowToast(e.toString());
      }
    }
  }

  RentalItem? _findLinkedItem(String itemId) {
    for (final item in widget.appState.items) {
      if (item.id == itemId) return item;
    }
    for (final item in widget.appState.myListings) {
      if (item.id == itemId) return item;
    }
    return null;
  }

  void _openContactProfile(ChatThread chat) {
    final otherId = chat.contactId.isNotEmpty
        ? chat.contactId
        : (widget.appState.currentUserId == chat.renterId
            ? chat.ownerId
            : chat.renterId);
    if (otherId.isEmpty) return;

    showPublicProfileSheet(
      context,
      appState: widget.appState,
      userId: otherId,
      fallbackName: chat.contactName,
      fallbackAvatarUrl: chat.contactAvatarUrl,
      fallbackSector: chat.contactSector,
      fallbackRating: chat.contactRating,
      fallbackPhone: chat.whatsapp,
      contextItemTitle: chat.itemTitle,
      onOpenItem: (item) => widget.appState.openItemDetail(
        item.id,
        fromScreen: AppScreen.chatThread,
      ),
      onOpenWhatsApp: widget.onOpenWhatsApp,
      onShowToast: widget.onShowToast,
    );
  }

  @override
  Widget build(BuildContext context) {
    final chat = widget.appState.activeChatOrNull;
    if (chat == null) {
      return Center(
        child: ElevatedButton(
          onPressed: widget.appState.goBack,
          child: const Text('Back to Messages'),
        ),
      );
    }

    final linkedItem = _findLinkedItem(chat.itemId);
    final refTitle = linkedItem?.title ?? chat.itemTitle;
    final refCategory = linkedItem?.category ?? chat.itemCategory;
    final refPrice = linkedItem?.price ?? chat.itemPrice;
    final refPriceUnit = linkedItem?.priceUnit ?? chat.itemPriceUnit;
    final refLocation = linkedItem?.sector ?? chat.itemLocation;
    final refImageUrl = linkedItem?.primaryImageUrl ?? chat.primaryItemImageUrl;
    final refEmoji = linkedItem?.emoji ?? chat.itemEmoji;

    return Container(
      color: AppColors.background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ResponsiveBreakpoints.maxChatWidth,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.background,
              border: ResponsiveBreakpoints.isMobileContext(context)
                  ? null
                  : const Border.symmetric(
                      vertical: BorderSide(color: AppColors.border),
                    ),
            ),
            child: Column(
        children: [
          // Header with Clickable Person Profile + WhatsApp Button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: widget.appState.goBack,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => _openContactProfile(chat),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          UserAvatar(
                            avatarUrl: chat.contactAvatarUrl,
                            initials: chat.contactInitials,
                            size: 36,
                            borderRadius: 12,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        chat.contactName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 16,
                                      color: AppColors.muted,
                                    ),
                                  ],
                                ),
                                const Text(
                                  'Tap to view profile',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.secondary,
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
                const SizedBox(width: 6),
                ElevatedButton(
                  onPressed: !hasWhatsAppNumber(chat.whatsapp)
                      ? null
                      : () => widget.onOpenWhatsApp(
                            WhatsAppSheetData(
                              owner: chat.contactName,
                              number: chat.whatsapp,
                              itemTitle: refTitle,
                            ),
                          ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: const Text(
                    'WhatsApp',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),

          // Messages List + Floating Rental Item Reference Card pinned at top
          Expanded(
            child: Stack(
              children: [
                if (widget.appState.threadError != null)
                  Center(
                    child: LoadError(
                      subject: 'messages',
                      retry: () => widget.appState.openChatThread(chat.id),
                    ),
                  )
                else
                  ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 92, 16, 16),
                    itemCount: chat.messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final msg = chat.messages[index];
                      return Align(
                        alignment: msg.isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.72,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: msg.isMe
                                  ? AppColors.primary
                                  : AppColors.surface,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: Radius.circular(msg.isMe ? 16 : 4),
                                bottomRight: Radius.circular(msg.isMe ? 4 : 16),
                              ),
                              border: msg.isMe
                                  ? null
                                  : Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: msg.isMe
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.text,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.45,
                                    color: msg.isMe
                                        ? Colors.white
                                        : AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      msg.time,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        color: msg.isMe
                                            ? Colors.white.withValues(alpha: 0.65)
                                            : AppColors.primaryOpacity(0.45),
                                      ),
                                    ),
                                    if (msg.isMe && (msg.isPending || msg.isFailed)) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        msg.isFailed
                                            ? Icons.error_outline_rounded
                                            : Icons.schedule_rounded,
                                        size: 11,
                                        color: msg.isFailed
                                            ? const Color(0xFFFFB4AB)
                                            : AppColors.accent,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                // Floating Clickable Rental Item Reference Card
                if (chat.itemId.isNotEmpty)
                  Positioned(
                    top: 10,
                    left: 12,
                    right: 12,
                    child: _FloatingListingReferenceCard(
                      title: refTitle,
                      category: refCategory,
                      price: refPrice,
                      priceUnit: refPriceUnit,
                      location: refLocation,
                      imageUrl: refImageUrl,
                      fallbackEmoji: refEmoji,
                      onTap: () => widget.appState.openItemDetail(
                        chat.itemId,
                        fromScreen: AppScreen.chatThread,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Input Bar
          Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    onSubmitted: (_) => _send(),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(
                          color: AppColors.secondaryOpacity(0.6),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _send,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: const Text(
                    'Send',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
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
    );
  }
}

class _FloatingListingReferenceCard extends StatelessWidget {
  final String title;
  final String category;
  final int price;
  final String priceUnit;
  final String location;
  final String? imageUrl;
  final String fallbackEmoji;
  final VoidCallback onTap;

  const _FloatingListingReferenceCard({
    required this.title,
    required this.category,
    required this.price,
    required this.priceUnit,
    required this.location,
    required this.imageUrl,
    required this.fallbackEmoji,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final itemIcon = listingIconFor(title, category);
    final subtitleParts = <String>[
      if (price > 0) '${formatPKR(price)}/$priceUnit',
      if (location.trim().isNotEmpty) location.split(',').first.trim(),
    ];

    return Material(
      color: AppColors.surface.withValues(alpha: 0.97),
      borderRadius: BorderRadius.circular(16),
      elevation: 4,
      shadowColor: AppColors.primaryOpacity(0.16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              // Item Photo / Icon Thumbnail
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.mist,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: ListingImage(
                  source: imageUrl,
                  fallbackIcon: itemIcon,
                  fallbackEmoji: fallbackEmoji,
                  iconSize: 22,
                  width: 46,
                  height: 46,
                ),
              ),
              const SizedBox(width: 10),
              // Reference Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(itemIcon, size: 11, color: AppColors.secondary),
                        const SizedBox(width: 4),
                        const Text(
                          'RENTING ITEM',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitleParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View Ad',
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
    );
  }
}
