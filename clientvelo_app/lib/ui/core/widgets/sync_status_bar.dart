import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../app_theme.dart';

/// Compact connection & offline-sync status indicator.
class SyncStatusBar extends StatelessWidget {
  final bool isWsConnected;
  final bool isOfflineCache;
  final int pendingSyncCount;
  final VoidCallback? onSyncPressed;

  const SyncStatusBar({
    super.key,
    required this.isWsConnected,
    required this.isOfflineCache,
    required this.pendingSyncCount,
    this.onSyncPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isWsConnected
        ? AppColors.success
        : (isOfflineCache ? AppColors.warning : AppColors.info);
    final label = isWsConnected
        ? 'Live WS Connected'
        : (isOfflineCache ? 'Offline Cache Mode' : 'REST Synced');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              pendingSyncCount > 0
                  ? '$label · $pendingSyncCount queued for sync'
                  : label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onSyncPressed != null)
            TextButton.icon(
              onPressed: onSyncPressed,
              icon: const Icon(Icons.sync_rounded, size: 15),
              label: const Text('Sync'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accentTeal,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
        ],
      ),
    );
  }
}
