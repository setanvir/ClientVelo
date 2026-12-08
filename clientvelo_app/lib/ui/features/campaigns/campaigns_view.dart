import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../data/models/campaign_model.dart';
import '../../../data/models/mock_data.dart';
import '../../../data/models/user_model.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/pro_gate_dialog.dart';
import '../shell/app_view_model.dart';
import 'campaigns_view_model.dart';

class CampaignsView extends StatelessWidget {
  const CampaignsView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CampaignsViewModel>();
    final appVm = context.watch<AppViewModel>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkCard : AppColors.cardWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    return RefreshIndicator(
      onRefresh: () => vm.loadCampaigns(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Campaign Tracker',
                            style: GoogleFonts.inter(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${vm.campaigns.length} campaigns · ${appVm.isPro ? "Pro Unlimited" : "Free Limit: 2 active"}',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () =>
                          _openNewCampaignModal(context, vm, appVm),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New Campaign'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Summary Bar
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryNavy, Color(0xFF1E293B)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _summaryItem(
                        'Active',
                        '${vm.activeCount}',
                        Icons.play_circle_fill_rounded,
                      ),
                      Container(width: 1, height: 40, color: Colors.white24),
                      _summaryItem(
                        'Total Sent',
                        '${vm.totalSent}',
                        Icons.send_rounded,
                      ),
                      Container(width: 1, height: 40, color: Colors.white24),
                      _summaryItem(
                        'Reply Rate',
                        '${vm.avgReplyRate.toStringAsFixed(1)}%',
                        Icons.trending_up_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (vm.isLoading) const LinearProgressIndicator(minHeight: 2),

                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth > 760) {
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 520,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          mainAxisExtent: 175,
                        ),
                        itemCount: vm.campaigns.length,
                        itemBuilder: (context, idx) => _CampaignCard(
                          campaign: vm.campaigns[idx],
                          cardColor: cardColor,
                          borderColor: borderColor,
                          isDark: isDark,
                        ),
                      );
                    }
                    return Column(
                      children: vm.campaigns
                          .map((c) => _CampaignCard(
                                campaign: c,
                                cardColor: cardColor,
                                borderColor: borderColor,
                                isDark: isDark,
                              ))
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openNewCampaignModal(
    BuildContext context,
    CampaignsViewModel vm,
    AppViewModel appVm,
  ) {
    if (!vm.canCreateCampaign(appVm.user.tier)) {
      showProGateDialog(
        context,
        featureName: 'Unlimited Active Campaigns',
        freeLimitNote:
            'You already have ${vm.activeCount} active campaigns (Free Plan limit is ${appVm.tierLimits.maxActiveCampaigns}).',
        onUpgradeToPro: () => appVm.setSubscriptionTier(SubscriptionTier.pro),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    String niche = kSupportedNiches.first;
    final cityCtrl = TextEditingController(text: 'Aruba');
    final targetCtrl = TextEditingController(text: '10');
    final intervalCtrl = TextEditingController(text: '5');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Outreach Campaign',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Campaign Name',
                    hintText: 'e.g. Aruba Car Rental Outreach',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length < 3) {
                      return 'Campaign name must be at least 3 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: niche,
                  decoration: const InputDecoration(labelText: 'Niche'),
                  items: kSupportedNiches
                      .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) niche = v;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: cityCtrl,
                  decoration: const InputDecoration(labelText: 'Target City'),
                  validator: (v) {
                    if (v == null || v.trim().length < 2) {
                      return 'Enter a valid city';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: targetCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Target Leads'),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null || n < 1 || n > 500) {
                            return '1 - 500';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: intervalCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Interval (mins)'),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null || n < 1 || n > 120) {
                            return '1 - 120';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final (created, syncedOnline, tierError) =
                          await vm.createCampaign(
                        name: nameCtrl.text.trim(),
                        niche: niche,
                        city: cityCtrl.text.trim(),
                        targetLeads: int.parse(targetCtrl.text.trim()),
                        sendIntervalMinutes: int.parse(intervalCtrl.text.trim()),
                        tier: appVm.user.tier,
                      );
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (tierError != null) {
                        showProGateDialog(
                          context,
                          featureName: 'Unlimited Active Campaigns',
                          freeLimitNote: tierError,
                          onUpgradeToPro: () =>
                              appVm.setSubscriptionTier(SubscriptionTier.pro),
                        );
                        return;
                      }
                      if (created != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              syncedOnline
                                  ? 'Campaign "${created.name}" synced to backend!'
                                  : 'Offline: "${created.name}" saved locally & queued for sync',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.rocket_launch_rounded),
                    label: const Text('Launch Campaign'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.accentTeal, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.inter(
              fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
        ),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 11, color: Colors.white60),
        ),
      ],
    );
  }
}

class _CampaignCard extends StatelessWidget {
  final Campaign campaign;
  final Color cardColor;
  final Color borderColor;
  final bool isDark;

  const _CampaignCard({
    required this.campaign,
    required this.cardColor,
    required this.borderColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: campaign.isActive
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      campaign.name,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${campaign.niche} · ${campaign.city} · ${campaign.sendIntervalMinutes}m interval',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: campaign.isActive
                      ? AppColors.success.withValues(alpha: 0.12)
                      : (isDark ? AppColors.darkBorder : AppColors.border)
                          .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  campaign.isActive ? 'Active' : 'Completed',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: campaign.isActive
                        ? AppColors.success
                        : (isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: campaign.progress,
              backgroundColor: isDark ? AppColors.darkBorder : AppColors.border,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.accentTeal),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${campaign.sentCount}/${campaign.totalLeads} emails sent',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _statBadge(Icons.reply_rounded,
                  '${campaign.repliedCount} replies', AppColors.success, isDark),
              _statBadge(Icons.error_outline,
                  '${campaign.bouncedCount} bounced', AppColors.error, isDark),
              _statBadge(
                  Icons.percent,
                  '${campaign.replyRate.toStringAsFixed(1)}% rate',
                  AppColors.info,
                  isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBadge(IconData icon, String text, Color color, bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color:
                isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
