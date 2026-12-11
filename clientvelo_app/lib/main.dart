import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/repositories/campaign_repository.dart';
import 'data/repositories/lead_repository.dart';
import 'data/services/api_service.dart';
import 'data/services/local_cache_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/websocket_service.dart';
import 'ui/core/app_theme.dart';
import 'ui/features/campaigns/campaigns_view_model.dart';
import 'ui/features/leads/leads_view_model.dart';
import 'ui/features/shell/app_view_model.dart';
import 'ui/features/shell/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final cache = LocalCacheService();
  await cache.init();

  final notifications = NotificationService();
  await notifications.init();

  final api = ApiService();
  final webSocket = WebSocketService();
  final leadRepo = LeadRepository(api: api, cache: cache);
  final campaignRepo = CampaignRepository(api: api, cache: cache);

  runApp(
    ClientVeloApp(
      api: api,
      cache: cache,
      webSocket: webSocket,
      notifications: notifications,
      leadRepository: leadRepo,
      campaignRepository: campaignRepo,
    ),
  );
}

class ClientVeloApp extends StatelessWidget {
  final ApiService api;
  final LocalCacheService cache;
  final WebSocketService webSocket;
  final NotificationService notifications;
  final LeadRepository leadRepository;
  final CampaignRepository campaignRepository;

  const ClientVeloApp({
    super.key,
    required this.api,
    required this.cache,
    required this.webSocket,
    required this.notifications,
    required this.leadRepository,
    required this.campaignRepository,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AppViewModel(
            api: api,
            cache: cache,
            webSocket: webSocket,
            notifications: notifications,
            leadRepository: leadRepository,
            campaignRepository: campaignRepository,
          )..startBackgroundSyncLoop(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              LeadsViewModel(repository: leadRepository)..loadLeads(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              CampaignsViewModel(repository: campaignRepository)..loadCampaigns(),
        ),
      ],
      child: Consumer<AppViewModel>(
        builder: (context, appVm, _) => MaterialApp(
          title: 'ClientVelo',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: appVm.themeMode,
          initialRoute: '/',
          routes: {
            '/': (_) => const HomeShell(),
          },
        ),
      ),
    );
  }
}
