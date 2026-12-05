import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/models/lead_model.dart';
import '../app_theme.dart';

class LeadStatusChip extends StatelessWidget {
  final LeadStatus status;

  const LeadStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, bgColor) = switch (status) {
      LeadStatus.discovered => (
          AppColors.info,
          AppColors.info.withValues(alpha: 0.12),
        ),
      LeadStatus.enriched => (
          const Color(0xFF8B5CF6),
          const Color(0xFF8B5CF6).withValues(alpha: 0.12),
        ),
      LeadStatus.validated => (
          const Color(0xFF0EA5E9),
          const Color(0xFF0EA5E9).withValues(alpha: 0.12),
        ),
      LeadStatus.qualified || LeadStatus.needsReview => (
          AppColors.warning,
          AppColors.warning.withValues(alpha: 0.14),
        ),
      LeadStatus.approved => (
          AppColors.accentTeal,
          AppColors.accentTeal.withValues(alpha: 0.12),
        ),
      LeadStatus.drafted => (
          const Color(0xFF6366F1),
          const Color(0xFF6366F1).withValues(alpha: 0.12),
        ),
      LeadStatus.sent => (
          AppColors.success,
          AppColors.success.withValues(alpha: 0.12),
        ),
      LeadStatus.replied => (
          AppColors.success,
          AppColors.success.withValues(alpha: 0.2),
        ),
      LeadStatus.bounced || LeadStatus.optedOut => (
          AppColors.error,
          AppColors.error.withValues(alpha: 0.12),
        ),
      LeadStatus.skipped => (
          AppColors.textSecondary,
          AppColors.textSecondary.withValues(alpha: 0.12),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
