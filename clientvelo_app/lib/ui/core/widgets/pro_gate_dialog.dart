import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../app_theme.dart';

/// Displays Free vs. Pro tier gating explanation and allows one-click upgrade.
Future<void> showProGateDialog(
  BuildContext context, {
  required String featureName,
  required String freeLimitNote,
  required VoidCallback onUpgradeToPro,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accentTeal.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.accentTeal,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Pro Feature Locked',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 17),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            featureName,
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            freeLimitNote,
            style: GoogleFonts.inter(fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.accentTeal.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.accentTeal.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              'Pro Plan unlocks: up to 50 leads/run, unlimited active campaigns, advanced score filters, priority server queue & full CSV exports.',
              style: GoogleFonts.inter(fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Keep Free Plan'),
        ),
        ElevatedButton.icon(
          onPressed: () {
            onUpgradeToPro();
            Navigator.of(ctx).pop();
          },
          icon: const Icon(Icons.rocket_launch_rounded, size: 16),
          label: const Text('Upgrade to Pro'),
        ),
      ],
    ),
  );
}
