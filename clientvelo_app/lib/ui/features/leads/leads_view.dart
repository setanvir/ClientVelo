import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../data/models/lead_model.dart';
import '../../../data/models/mock_data.dart';
import '../../../data/models/user_model.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/lead_status_chip.dart';
import '../../core/widgets/pro_gate_dialog.dart';
import '../shell/app_view_model.dart';
import 'leads_view_model.dart';

class LeadsView extends StatefulWidget {
  const LeadsView({super.key});

  @override
  State<LeadsView> createState() => _LeadsViewState();
}

class _LeadsViewState extends State<LeadsView> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LeadsViewModel>();
    final appVm = context.watch<AppViewModel>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkCard : AppColors.cardWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final leads = vm.filteredLeads;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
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
                                'Lead Discovery',
                                style: GoogleFonts.inter(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? AppColors.darkTextPrimary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${leads.length} of ${vm.allLeads.length} leads shown · ${vm.fromCache ? "Offline Cache" : "Live Backend"}',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _handleExportCsv(context, vm, appVm),
                          icon: Icon(
                            appVm.isPro
                                ? Icons.download_rounded
                                : Icons.lock_outline_rounded,
                            size: 16,
                          ),
                          label: const Text('Export CSV'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Search Bar
                    TextField(
                      controller: _searchCtrl,
                      onChanged: vm.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'Search leads by name, niche, city, email...',
                        prefixIcon: const Icon(Icons.search,
                            color: AppColors.textSecondary),
                        suffixIcon: vm.searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  vm.setSearchQuery('');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Status + Pro Score Filter Row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('All', null, vm, isDark),
                          _buildFilterChip(
                              'New', LeadStatus.discovered, vm, isDark),
                          _buildFilterChip(
                              'Enriched', LeadStatus.enriched, vm, isDark),
                          _buildFilterChip(
                              'Qualified', LeadStatus.qualified, vm, isDark),
                          _buildFilterChip('Sent', LeadStatus.sent, vm, isDark),
                          _buildFilterChip(
                              'Replied', LeadStatus.replied, vm, isDark),
                          const SizedBox(width: 6),
                          ActionChip(
                            avatar: Icon(
                              appVm.isPro
                                  ? Icons.filter_alt_rounded
                                  : Icons.lock_rounded,
                              size: 16,
                              color: AppColors.accentTeal,
                            ),
                            label: Text(
                              vm.minScoreFilter > 0
                                  ? 'Score ≥ ${vm.minScoreFilter.toInt()}%'
                                  : 'Score ≥ 80% (Pro)',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onPressed: () {
                              final nextScore =
                                  vm.minScoreFilter >= 80 ? 0.0 : 80.0;
                              final allowed = vm.setMinScoreFilter(
                                  nextScore, appVm.user.tier);
                              if (!allowed) {
                                showProGateDialog(
                                  context,
                                  featureName:
                                      'Advanced Qualification Score Filtering',
                                  freeLimitNote:
                                      'Score-based lead filtering is locked on the Free Plan.',
                                  onUpgradeToPro: () =>
                                      appVm.setSubscriptionTier(
                                          SubscriptionTier.pro),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (vm.isLoading) const LinearProgressIndicator(minHeight: 2),

              // Responsive Grid / List
              Expanded(
                child: leads.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No leads match your filters',
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                vm.clearFilters();
                              },
                              child: const Text('Clear Filters'),
                            ),
                          ],
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth > 760) {
                            return GridView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 88),
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 460,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                mainAxisExtent: 148,
                              ),
                              itemCount: leads.length,
                              itemBuilder: (context, idx) => _LeadCard(
                                lead: leads[idx],
                                cardColor: cardColor,
                                borderColor: borderColor,
                                isDark: isDark,
                                onTap: () =>
                                    _showLeadDetail(context, leads[idx], vm, appVm),
                              ),
                            );
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 88),
                            itemCount: leads.length,
                            itemBuilder: (context, idx) => _LeadCard(
                              lead: leads[idx],
                              cardColor: cardColor,
                              borderColor: borderColor,
                              isDark: isDark,
                              onTap: () =>
                                  _showLeadDetail(context, leads[idx], vm, appVm),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showDiscoverFormSheet(context, vm, appVm),
        backgroundColor: AppColors.accentTeal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.radar_rounded),
        label: Text('Discover', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    LeadStatus? status,
    LeadsViewModel vm,
    bool isDark,
  ) {
    final isSelected = vm.filterStatus == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => vm.setFilterStatus(status),
        selectedColor: AppColors.accentTeal.withValues(alpha: 0.16),
        checkmarkColor: AppColors.accentTeal,
        labelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          color: isSelected
              ? AppColors.accentTeal
              : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(
          color: isSelected
              ? AppColors.accentTeal
              : (isDark ? AppColors.darkBorder : AppColors.border),
        ),
      ),
    );
  }

  void _handleExportCsv(
    BuildContext context,
    LeadsViewModel vm,
    AppViewModel appVm,
  ) {
    final (csv, tierError) = vm.exportCsv(appVm.user.tier);
    if (tierError != null) {
      showProGateDialog(
        context,
        featureName: 'Unlimited CSV Lead Exports',
        freeLimitNote: tierError,
        onUpgradeToPro: () => appVm.setSubscriptionTier(SubscriptionTier.pro),
      );
      return;
    }
    if (csv != null) {
      Clipboard.setData(ClipboardData(text: csv));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Exported ${vm.filteredLeads.length} leads to CSV (copied to clipboard)',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showDiscoverFormSheet(
    BuildContext context,
    LeadsViewModel vm,
    AppViewModel appVm,
  ) {
    final formKey = GlobalKey<FormState>();
    String selectedNiche = kSupportedNiches.first;
    final cityCtrl = TextEditingController(text: 'Aruba');
    final limitCtrl = TextEditingController(
      text: '${appVm.tierLimits.maxDiscoverPerRun}',
    );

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Discover Local Leads',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                appVm.isPro
                    ? 'Pro Plan: up to 50 leads per run'
                    : 'Free Plan limit: max 10 leads per run',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedNiche,
                decoration: const InputDecoration(labelText: 'Business Niche'),
                items: kSupportedNiches
                    .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) selectedNiche = v;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: cityCtrl,
                decoration: const InputDecoration(
                  labelText: 'Target City',
                  hintText: 'e.g. Aruba, Dhaka, Miami',
                ),
                validator: (val) {
                  if (val == null || val.trim().length < 2) {
                    return 'Enter a valid city name (min 2 characters)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: limitCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Lead Limit',
                  hintText: '1 - 50',
                ),
                validator: (val) {
                  final parsed = int.tryParse(val?.trim() ?? '');
                  if (parsed == null || parsed < 1 || parsed > 50) {
                    return 'Enter a number between 1 and 50';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final limit = int.parse(limitCtrl.text.trim());
                    final (sentOnline, tierError) = await vm.runDiscovery(
                      niche: selectedNiche,
                      city: cityCtrl.text.trim(),
                      limit: limit,
                      tier: appVm.user.tier,
                    );
                    if (!ctx.mounted) return;
                    if (tierError != null) {
                      Navigator.of(ctx).pop();
                      showProGateDialog(
                        context,
                        featureName: 'High-Volume Lead Discovery',
                        freeLimitNote: tierError,
                        onUpgradeToPro: () =>
                            appVm.setSubscriptionTier(SubscriptionTier.pro),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          sentOnline
                              ? 'Discovery job started for $selectedNiche in ${cityCtrl.text.trim()}'
                              : 'Offline: Discovery queued for auto-sync when reconnected',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.radar_rounded),
                  label: const Text('Start Discovery'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLeadDetail(
    BuildContext context,
    Lead lead,
    LeadsViewModel vm,
    AppViewModel appVm,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lead.businessName,
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${lead.category} · ${lead.city}',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  LeadStatusChip(status: lead.status),
                ],
              ),
              const SizedBox(height: 18),
              _detailRow(Icons.email_outlined, 'Email',
                  lead.email ?? 'Not found', isDark),
              _detailRow(Icons.phone_outlined, 'Phone',
                  lead.phone ?? 'Not found', isDark),
              _detailRow(Icons.language, 'Website',
                  lead.website ?? 'No website', isDark),
              _detailRow(Icons.bug_report_outlined, 'Primary Issue',
                  lead.primaryIssue ?? 'Not audited', isDark),
              _detailRow(
                  Icons.score,
                  'Score',
                  lead.qualificationScore != null
                      ? '${lead.qualificationScore!.toInt()}%'
                      : 'N/A',
                  isDark),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await vm.markAsReplied(lead.id);
                        await appVm.triggerSimulatedReply(
                          businessName: lead.businessName,
                          email: lead.email ?? 'contact@lead.com',
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      icon: const Icon(Icons.reply_rounded, size: 18),
                      label: const Text('Mark Replied'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.accentTeal),
          const SizedBox(width: 10),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color:
                  isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _LeadCard extends StatelessWidget {
  final Lead lead;
  final Color cardColor;
  final Color borderColor;
  final bool isDark;
  final VoidCallback onTap;

  const _LeadCard({
    required this.lead,
    required this.cardColor,
    required this.borderColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.accentTeal.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        lead.businessName.isNotEmpty
                            ? lead.businessName[0].toUpperCase()
                            : '?',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentTeal,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lead.businessName,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${lead.category} · ${lead.city}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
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
                  LeadStatusChip(status: lead.status),
                ],
              ),
              if (lead.email != null || lead.phone != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    lead.email ?? lead.phone ?? '',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (lead.qualificationScore != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (lead.qualificationScore! / 100).clamp(0, 1),
                            backgroundColor:
                                isDark ? AppColors.darkBorder : AppColors.border,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              lead.qualificationScore! >= 80
                                  ? AppColors.success
                                  : lead.qualificationScore! >= 60
                                      ? AppColors.warning
                                      : AppColors.error,
                            ),
                            minHeight: 4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${lead.qualificationScore!.toInt()}%',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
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
