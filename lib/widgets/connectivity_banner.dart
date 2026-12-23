import 'package:flutter/material.dart';
import '../models/sync_models.dart';
import '../theme/app_theme.dart';

/// Compact, non-intrusive connectivity and sync indicator placed at the top of
/// the marketplace shell without altering any existing screen layouts.
class ConnectivityBanner extends StatelessWidget {
  final SyncUiStatus status;
  final int pendingCount;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const ConnectivityBanner({
    super.key,
    required this.status,
    this.pendingCount = 0,
    this.errorMessage,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    // Stay completely invisible when online & idle with no pending items so the
    // existing BaantLo UI stays clean and unchanged.
    if (status == SyncUiStatus.online && pendingCount == 0) {
      return const SizedBox.shrink();
    }

    final (bg, fg, icon, label) = switch (status) {
      SyncUiStatus.offline => (
          const Color(0xFF1E2B27),
          AppColors.cream,
          Icons.wifi_off_rounded,
          pendingCount > 0
              ? 'Offline · $pendingCount pending ${pendingCount == 1 ? 'change' : 'changes'}'
              : 'Offline · showing saved listings',
        ),
      SyncUiStatus.syncing => (
          AppColors.primary,
          AppColors.cream,
          Icons.sync_rounded,
          pendingCount > 0
              ? 'Syncing $pendingCount ${pendingCount == 1 ? 'change' : 'changes'}…'
              : 'Syncing…',
        ),
      SyncUiStatus.completed => (
          AppColors.secondary,
          Colors.white,
          Icons.cloud_done_rounded,
          'Sync completed',
        ),
      SyncUiStatus.failed => (
          const Color(0xFF8C2620),
          Colors.white,
          Icons.cloud_off_rounded,
          errorMessage != null && errorMessage!.isNotEmpty
              ? 'Sync failed · tap to retry'
              : 'Sync failed · tap to retry',
        ),
      SyncUiStatus.online => (
          AppColors.primary,
          AppColors.cream,
          Icons.cloud_upload_outlined,
          '$pendingCount pending ${pendingCount == 1 ? 'change' : 'changes'} · tap to sync',
        ),
    };

    final tappable = (status == SyncUiStatus.failed ||
            (status == SyncUiStatus.online && pendingCount > 0)) &&
        onRetry != null;

    return Material(
      color: bg,
      child: InkWell(
        onTap: tappable ? onRetry : null,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (status == SyncUiStatus.syncing)
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: AppColors.accent,
                  ),
                )
              else
                Icon(icon, size: 14, color: fg),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              if (tappable) ...[
                const SizedBox(width: 6),
                Icon(Icons.refresh_rounded, size: 13, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
