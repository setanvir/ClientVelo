import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/notification_banner.dart';
import '../campaigns/campaigns_view.dart';
import '../dashboard/dashboard_view.dart';
import '../leads/leads_view.dart';
import '../settings/settings_view.dart';
import 'app_view_model.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _views = [
    DashboardView(),
    LeadsView(),
    CampaignsView(),
    SettingsView(),
  ];

  @override
  Widget build(BuildContext context) {
    final appVm = context.watch<AppViewModel>();
    final isDark = appVm.isDarkMode;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryNavy, AppColors.accentTeal],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.bolt_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Text('ClientVelo'),
              ],
            ),
            actions: [
              IconButton(
                tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                onPressed: appVm.toggleTheme,
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
              ),
              Stack(
                children: [
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () => _showAlertsSheet(context, appVm),
                    icon: const Icon(Icons.notifications_outlined),
                  ),
                  if (appVm.unreadAlertsCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${appVm.unreadAlertsCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Stack(
            children: [
              if (isWide)
                Row(
                  children: [
                    NavigationRail(
                      selectedIndex: appVm.selectedIndex,
                      onDestinationSelected: appVm.setTab,
                      extended: constraints.maxWidth > 1050,
                      backgroundColor: isDark
                          ? AppColors.darkSurface
                          : AppColors.cardWhite,
                      indicatorColor:
                          AppColors.accentTeal.withValues(alpha: 0.16),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.dashboard_outlined),
                          selectedIcon: Icon(Icons.dashboard_rounded,
                              color: AppColors.accentTeal),
                          label: Text('Dashboard'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.people_outline_rounded),
                          selectedIcon: Icon(Icons.people_alt_rounded,
                              color: AppColors.accentTeal),
                          label: Text('Leads'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.campaign_outlined),
                          selectedIcon: Icon(Icons.campaign_rounded,
                              color: AppColors.accentTeal),
                          label: Text('Campaigns'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.settings_outlined),
                          selectedIcon: Icon(Icons.settings_rounded,
                              color: AppColors.accentTeal),
                          label: Text('Settings'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: _views[appVm.selectedIndex]),
                  ],
                )
              else
                _views[appVm.selectedIndex],

              // Floating real-time WebSocket alert banner
              if (appVm.activeBanner != null)
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: RealtimeNotificationBanner(
                        event: appVm.activeBanner!,
                        onDismiss: appVm.dismissBanner,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: appVm.selectedIndex,
                  onDestinationSelected: appVm.setTab,
                  height: 68,
                  elevation: 0,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard_rounded,
                          color: AppColors.accentTeal),
                      label: 'Dashboard',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.people_outline_rounded),
                      selectedIcon: Icon(Icons.people_alt_rounded,
                          color: AppColors.accentTeal),
                      label: 'Leads',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.campaign_outlined),
                      selectedIcon: Icon(Icons.campaign_rounded,
                          color: AppColors.accentTeal),
                      label: 'Campaigns',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings_rounded,
                          color: AppColors.accentTeal),
                      label: 'Settings',
                    ),
                  ],
                ),
        );
      },
    );
  }

  void _showAlertsSheet(BuildContext context, AppViewModel appVm) {
    appVm.markAllAlertsRead();
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Live Activity & Reply Alerts',
                  style: GoogleFonts.inter(
                      fontSize: 17, fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: () {
                    appVm.triggerSimulatedReply();
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Simulate Reply'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (appVm.alerts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No real-time alerts yet. Connect WebSocket or tap Simulate Reply.',
                    style: GoogleFonts.inter(
                        fontSize: 13, color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: appVm.alerts.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, idx) {
                    final alert = appVm.alerts[idx];
                    return ListTile(
                      leading: const Icon(
                        Icons.mark_email_unread_rounded,
                        color: AppColors.accentTeal,
                      ),
                      title: Text(alert.title,
                          style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                      subtitle: Text(alert.message,
                          style: GoogleFonts.inter(fontSize: 12)),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
