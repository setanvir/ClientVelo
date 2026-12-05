import 'dart:async';
import 'package:flutter/material.dart';
import '../../../data/models/dashboard_metrics.dart';
import '../../../data/models/mock_data.dart';
import '../../../data/models/realtime_event.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/campaign_repository.dart';
import '../../../data/repositories/lead_repository.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/local_cache_service.dart';
import '../../../data/services/notification_service.dart';
import '../../../data/services/websocket_service.dart';

/// Global application ViewModel managing theme, navigation, subscription tier,
/// backend REST/WebSocket connectivity, auto-sync, and real-time notifications.
class AppViewModel extends ChangeNotifier {
  final ApiService api;
  final LocalCacheService cache;
  final WebSocketService webSocket;
  final NotificationService notifications;
  final LeadRepository leadRepository;
  final CampaignRepository campaignRepository;

  ThemeMode _themeMode = ThemeMode.light;
  int _selectedIndex = 0;
  UserProfile _user = UserProfile.mockFreeUser;
  bool _autoSyncEnabled = true;
  bool _isSyncing = false;
  bool _isWsConnected = false;
  bool _isOfflineCache = true;
  String? _lastConnectionError;
  DateTime? _lastSyncedAt;

  DashboardMetrics _metrics = const DashboardMetrics(
    totalLeads: 8,
    emailsSent: 26,
    replies: 7,
    activeCampaigns: 2,
    replyRate: 26.9,
    bounceRate: 4.2,
    weeklyTrend: MockData.weeklyTrend,
  );

  final List<RealtimeEvent> _alerts = [];
  RealtimeEvent? _activeBanner;
  StreamSubscription<RealtimeEvent>? _wsSub;
  StreamSubscription<bool>? _wsConnSub;
  Timer? _syncTimer;
  Timer? _bannerTimer;

  AppViewModel({
    required this.api,
    required this.cache,
    required this.webSocket,
    required this.notifications,
    required this.leadRepository,
    required this.campaignRepository,
  }) {
    _restorePersistedSettings();
    _wsSub = webSocket.events.listen(_handleRealtimeEvent);
    _wsConnSub = webSocket.connectionState.listen((connected) {
      _isWsConnected = connected;
      if (connected) {
        _isOfflineCache = false;
        syncNow();
      }
      notifyListeners();
    });
  }

  // Getters
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  int get selectedIndex => _selectedIndex;
  UserProfile get user => _user;
  bool get isPro => _user.isPro;
  TierLimits get tierLimits => _user.limits;
  bool get autoSyncEnabled => _autoSyncEnabled;
  bool get isSyncing => _isSyncing;
  bool get isWsConnected => _isWsConnected;
  bool get isOfflineCache => _isOfflineCache;
  String? get lastConnectionError => _lastConnectionError;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  DashboardMetrics get metrics => _metrics;
  List<RealtimeEvent> get alerts => List.unmodifiable(_alerts);
  int get unreadAlertsCount => _alerts.where((e) => !e.isRead).length;
  RealtimeEvent? get activeBanner => _activeBanner;
  int get pendingSyncCount => cache.getPendingSyncItems().length;
  String get apiBaseUrl => api.baseUrl;
  String get sessionToken => api.sessionToken;

  void _restorePersistedSettings() {
    final darkRaw = cache.getSetting('darkMode');
    if (darkRaw == 'true') {
      _themeMode = ThemeMode.dark;
    }
    final tierRaw = cache.getSetting('tier');
    if (tierRaw == 'pro') {
      _user = UserProfile.mockProUser;
    }
    final savedUrl = cache.getSetting('apiUrl');
    final savedToken = cache.getSetting('apiToken');
    if (savedUrl != null || savedToken != null) {
      api.updateConfig(baseUrl: savedUrl, sessionToken: savedToken);
    }
    final autoSyncRaw = cache.getSetting('autoSync');
    if (autoSyncRaw == 'false') {
      _autoSyncEnabled = false;
    }
  }

  void startBackgroundSyncLoop() {
    _syncTimer?.cancel();
    if (!_autoSyncEnabled) return;
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_autoSyncEnabled && api.sessionToken.isNotEmpty) {
        syncNow();
      }
    });
  }

  void setTab(int index) {
    if (_selectedIndex == index) return;
    _selectedIndex = index;
    notifyListeners();
  }

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    cache.setSetting('darkMode', isDarkMode ? 'true' : 'false');
    notifyListeners();
  }

  void setSubscriptionTier(SubscriptionTier tier) {
    _user = tier == SubscriptionTier.pro
        ? UserProfile.mockProUser
        : UserProfile.mockFreeUser;
    cache.setSetting('tier', tier == SubscriptionTier.pro ? 'pro' : 'free');
    notifyListeners();
  }

  void setAutoSync(bool enabled) {
    _autoSyncEnabled = enabled;
    cache.setSetting('autoSync', enabled ? 'true' : 'false');
    if (enabled) {
      startBackgroundSyncLoop();
    } else {
      _syncTimer?.cancel();
    }
    notifyListeners();
  }

  Future<bool> configureAndConnect({
    required String baseUrl,
    required String sessionToken,
  }) async {
    api.updateConfig(baseUrl: baseUrl, sessionToken: sessionToken);
    await cache.setSetting('apiUrl', api.baseUrl);
    await cache.setSetting('apiToken', api.sessionToken);

    _lastConnectionError = null;
    if (api.sessionToken.isNotEmpty) {
      try {
        final healthy = await api.checkHealth();
        if (healthy) {
          _isOfflineCache = false;
          await webSocket.connect(
            httpBaseUrl: api.baseUrl,
            token: api.sessionToken,
          );
          await syncNow();
          notifyListeners();
          return true;
        }
      } catch (e) {
        _lastConnectionError = e.toString();
        _isOfflineCache = true;
      }
    } else {
      await webSocket.disconnect();
      _isOfflineCache = true;
    }
    notifyListeners();
    return false;
  }

  Future<void> syncNow() async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();

    try {
      await leadRepository.syncPendingItems();
      await campaignRepository.syncPendingItems();

      if (api.sessionToken.isNotEmpty) {
        final remoteMetrics = await api.fetchOverview();
        _metrics = remoteMetrics;
        _isOfflineCache = false;
        _lastConnectionError = null;
      } else {
        _refreshLocalMetrics();
      }
      _lastSyncedAt = DateTime.now();
    } catch (e) {
      _lastConnectionError = e.toString();
      _isOfflineCache = true;
      _refreshLocalMetrics();
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  void _refreshLocalMetrics() {
    final leads = cache.getCachedLeads();
    final campaigns = cache.getCachedCampaigns();
    final totalLeads = leads.isNotEmpty ? leads.length : MockData.leads.length;
    final sentCount = leads.isNotEmpty
        ? leads.where((l) => l.status.name == 'sent').length
        : 26;
    final repliedCount = leads.isNotEmpty
        ? leads.where((l) => l.status.name == 'replied').length
        : 7;
    final activeCamp = campaigns.isNotEmpty
        ? campaigns.where((c) => c.isActive).length
        : MockData.campaigns.where((c) => c.isActive).length;

    _metrics = DashboardMetrics(
      totalLeads: totalLeads,
      emailsSent: sentCount > 0 ? sentCount : 26,
      replies: repliedCount > 0 ? repliedCount : 7,
      activeCampaigns: activeCamp,
      replyRate: 26.9,
      bounceRate: 4.2,
      weeklyTrend: MockData.weeklyTrend,
    );
  }

  Future<void> triggerSimulatedReply({
    String businessName = 'Aruba Royal Car Rental',
    String email = 'contact@arubaroyal.com',
  }) async {
    if (api.sessionToken.isNotEmpty && _isWsConnected) {
      try {
        await api.simulateReply(businessName: businessName, email: email);
        return;
      } catch (_) {}
    }
    // Offline/Demo simulation through WebSocketService local stream
    webSocket.emitLocalEvent(
      RealtimeEvent(
        id: 'sim_${DateTime.now().microsecondsSinceEpoch}',
        type: 'lead_replied',
        title: 'Hot Reply: $businessName',
        message:
            '"Yes! Please send the 60-second mobile audit video." — $email',
        timestamp: DateTime.now(),
        data: {'businessName': businessName, 'email': email},
      ),
    );
  }

  void _handleRealtimeEvent(RealtimeEvent event) {
    if (event.type == 'connected') return;
    _alerts.insert(0, event);
    if (_alerts.length > 30) {
      _alerts.removeLast();
    }
    _activeBanner = event;
    notifications.showEventNotification(event);

    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 5), () {
      _activeBanner = null;
      notifyListeners();
    });
    notifyListeners();
  }

  void dismissBanner() {
    _bannerTimer?.cancel();
    _activeBanner = null;
    notifyListeners();
  }

  void markAllAlertsRead() {
    for (var i = 0; i < _alerts.length; i++) {
      _alerts[i] = _alerts[i].copyWith(isRead: true);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _bannerTimer?.cancel();
    _wsSub?.cancel();
    _wsConnSub?.cancel();
    super.dispose();
  }
}
