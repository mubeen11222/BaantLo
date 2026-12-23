import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

/// Strips non-numeric characters and normalizes leading local `0` to Pakistan
/// country code `92` (e.g., `+92 300 0000000` -> `923000000000`,
/// `0300-1234567` -> `923001234567`).
String sanitizeWhatsAppNumber(String phone) {
  var digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('0')) {
    digits = '92${digits.substring(1)}';
  }
  return digits;
}

bool hasWhatsAppNumber(String phone) {
  if (!RegExp(r'^\+?[0-9 ()-]+$').hasMatch(phone.trim())) return false;
  final digits = sanitizeWhatsAppNumber(phone);
  if (digits == '923000000000') return false;
  if (digits.startsWith('92')) return RegExp(r'^923\d{9}$').hasMatch(digits);
  return phone.trim().startsWith('+') && RegExp(r'^[1-9]\d{7,14}$').hasMatch(digits);
}

/// Builds a universal `https://wa.me/<digits>?text=<encoded>` link that works
/// reliably on both Flutter Web (Chrome) and mobile devices.
Uri buildWhatsAppUri({
  required String phone,
  required String itemTitle,
}) {
  final digits = sanitizeWhatsAppNumber(phone);
  final message =
      'Assalam-o-Alaikum! I saw your listing "$itemTitle" on BaantLo and would like to inquire about renting it.';
  final encodedMessage = Uri.encodeComponent(message);
  return Uri.parse('https://wa.me/$digits?text=$encodedMessage');
}

class WhatsAppSheetData {
  final String owner;
  final String number;
  final String itemTitle;

  const WhatsAppSheetData({
    required this.owner,
    required this.number,
    required this.itemTitle,
  });
}

class WhatsAppHandoffSheet extends StatelessWidget {
  final WhatsAppSheetData data;
  final VoidCallback onClose;
  final ValueChanged<String> onShowToast;

  const WhatsAppHandoffSheet({
    super.key,
    required this.data,
    required this.onClose,
    required this.onShowToast,
  });

  Future<void> _copyNumber() async {
    await Clipboard.setData(ClipboardData(text: data.number));
    onShowToast('WhatsApp number copied!');
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!hasWhatsAppNumber(data.number)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'No valid WhatsApp number. Please use in-app chat.',
          ),
        ),
      );
      return;
    }

    final uri = buildWhatsAppUri(
      phone: data.number,
      itemTitle: data.itemTitle,
    );

    // Call launchUrl directly without prior awaits (e.g. canLaunchUrl) so
    // Chrome does not block the popup tab.
    bool launched = false;
    try {
      launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
    } catch (_) {
      launched = false;
    }

    if (!launched) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open WhatsApp automatically. Please use the Copy button instead.',
          ),
        ),
      );
      return;
    }

    onClose();
    onShowToast('Opening WhatsApp chat with ${data.owner}...');
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClose,
      child: Container(
        color: AppColors.primaryOpacity(0.50),
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: AppColors.border)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 24,
                  offset: Offset(0, -6),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryOpacity(0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.chat_rounded,
                          color: AppColors.secondary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Continue on WhatsApp',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Regarding: ${data.itemTitle}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primaryOpacity(0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data.owner,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryOpacity(0.65),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                data.number,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _copyNumber,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Copy',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        flex: 10,
                        child: OutlinedButton(
                          onPressed: onClose,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.background,
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 16,
                        child: ElevatedButton(
                          onPressed: () => _openWhatsApp(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Open WhatsApp',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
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
      ),
    );
  }
}
