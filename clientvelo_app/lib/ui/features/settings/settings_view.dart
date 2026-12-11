import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../data/models/user_model.dart';
import '../../core/app_theme.dart';
import '../campaigns/campaigns_view_model.dart';
import '../leads/leads_view_model.dart';
import '../shell/app_view_model.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _urlCtrl;
  late TextEditingController _tokenCtrl;
  bool _isConnecting = false;

  @override
  void initState() {
    super.initState();
    final appVm = context.read<AppViewModel>();
    _urlCtrl = TextEditingController(text: appVm.apiBaseUrl);
    _tokenCtrl = TextEditingController(text: appVm.sessionToken);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appVm = context.watch<AppViewModel>();
    final isDark = appVm.isDarkMode;
    final cardColor = isDark ? AppColors.darkCard : AppColors.cardWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Settings',
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color:
                      isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Configure backend sync, appearance, and subscription tier',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),

              // Profile + Tier Switcher Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.accentTeal, Color(0xFF0D9488)],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(
                              appVm.user.initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appVm.user.name,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                appVm.user.email,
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
                        SegmentedButton<SubscriptionTier>(
                          style: ButtonStyle(
                            backgroundColor:
                                WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.selected)) {
                                return AppColors.accentTeal;
                              }
                              return null;
                            }),
                            foregroundColor:
                                WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.selected)) {
                                return Colors.white;
                              }
                              return isDark
                                  ? AppColors.darkTextPrimary
                                  : AppColors.textPrimary;
                            }),
                          ),
                          segments: const [
                            ButtonSegment(
                              value: SubscriptionTier.free,
                              label: Text('Free'),
                            ),
                            ButtonSegment(
                              value: SubscriptionTier.pro,
                              label: Text('Pro'),
                            ),
                          ],
                          selected: {appVm.user.tier},
                          onSelectionChanged: (set) {
                            appVm.setSubscriptionTier(set.first);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.accentTeal.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        appVm.isPro
                            ? 'Pro Plan Active: Up to 50 leads/run · Unlimited Campaigns · Priority Queue · Score Filters'
                            : 'Free Plan Active: Max 10 leads/run · Max 2 Active Campaigns · 15 emails/day · Basic Filters',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _sectionLabel('Appearance & Alerts', isDark),
              _settingsCard([
                ListTile(
                  leading: _iconBox(Icons.dark_mode_rounded),
                  title: const Text('Dark Mode'),
                  subtitle: const Text('Switch between light and dark themes'),
                  trailing: Switch(
                    value: isDark,
                    onChanged: (_) => appVm.toggleTheme(),
                    activeThumbColor: AppColors.accentTeal,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: _iconBox(Icons.notifications_active_rounded),
                  title: const Text('Test Real-Time Reply Alert'),
                  subtitle: const Text(
                    'Simulate WebSocket client reply + OS pop-up alert',
                  ),
                  trailing: OutlinedButton(
                    onPressed: () => appVm.triggerSimulatedReply(),
                    child: const Text('Simulate'),
                  ),
                ),
              ], cardColor, borderColor),
              const SizedBox(height: 20),

              _sectionLabel('Backend REST & WebSocket Connection', isDark),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _urlCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Backend API Base URL',
                          hintText: 'http://127.0.0.1:3000',
                        ),
                        validator: (v) {
                          final trimmed = v?.trim() ?? '';
                          final uri = Uri.tryParse(trimmed);
                          if (uri == null ||
                              !(uri.scheme == 'http' || uri.scheme == 'https') ||
                              uri.host.isEmpty) {
                            return 'Enter a valid http:// or https:// server URL';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _tokenCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Session Token (X-CV-Token)',
                          hintText: 'Paste token printed by npm run dev -- serve',
                        ),
                      ),
                      if (appVm.lastConnectionError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Connection fallback: ${appVm.lastConnectionError}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isConnecting
                                  ? null
                                  : () async {
                                      if (!_formKey.currentState!.validate()) {
                                        return;
                                      }
                                      setState(() => _isConnecting = true);
                                      final ok =
                                          await appVm.configureAndConnect(
                                        baseUrl: _urlCtrl.text.trim(),
                                        sessionToken: _tokenCtrl.text.trim(),
                                      );
                                      if (context.mounted) {
                                        await Future.wait([
                                          context
                                              .read<LeadsViewModel>()
                                              .loadLeads(),
                                          context
                                              .read<CampaignsViewModel>()
                                              .loadCampaigns(),
                                        ]);
                                        setState(() => _isConnecting = false);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(ok
                                                  ? 'Connected to Node.js backend & WebSocket!'
                                                  : 'Saved config. Running in Offline Cache mode.'),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      }
                                    },
                              icon: const Icon(Icons.link_rounded),
                              label: Text(_isConnecting
                                  ? 'Connecting...'
                                  : 'Connect & Sync'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _sectionLabel('Offline-First Storage (Hive)', isDark),
              _settingsCard([
                ListTile(
                  leading: _iconBox(Icons.sync_rounded),
                  title: const Text('Background Auto-Sync'),
                  subtitle: Text(
                    appVm.lastSyncedAt != null
                        ? 'Last synced: ${appVm.lastSyncedAt!.toLocal().toString().substring(11, 19)}'
                        : 'Auto-syncs every 30s when connected',
                  ),
                  trailing: Switch(
                    value: appVm.autoSyncEnabled,
                    onChanged: appVm.setAutoSync,
                    activeThumbColor: AppColors.accentTeal,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: _iconBox(Icons.storage_rounded),
                  title: const Text('Local Hive Cache'),
                  subtitle: Text(
                    '${appVm.cache.getCachedLeads().length} leads · ${appVm.pendingSyncCount} queued mutations',
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      final leadsVm = context.read<LeadsViewModel>();
                      final campaignsVm = context.read<CampaignsViewModel>();
                      await appVm.cache.clearAllData();
                      await leadsVm.loadLeads();
                      await campaignsVm.loadCampaigns();
                    },
                    child: const Text('Reset Cache'),
                  ),
                ),
              ], cardColor, borderColor),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'ClientVelo v1.0.0 · Mohammed Tanvir (232-134-001)',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBox(IconData icon) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.accentTeal.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: AppColors.accentTeal, size: 18),
    );
  }

  Widget _sectionLabel(String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color:
              isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _settingsCard(
    List<Widget> children,
    Color cardColor,
    Color borderColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(children: children),
    );
  }
}
