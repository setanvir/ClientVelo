import 'dart:convert';
import 'package:clientvelo_app/data/models/realtime_event.dart';
import 'package:clientvelo_app/data/models/user_model.dart';
import 'package:clientvelo_app/data/repositories/campaign_repository.dart';
import 'package:clientvelo_app/data/repositories/lead_repository.dart';
import 'package:clientvelo_app/data/services/api_service.dart';
import 'package:clientvelo_app/data/services/local_cache_service.dart';
import 'package:clientvelo_app/data/services/notification_service.dart';
import 'package:clientvelo_app/data/services/websocket_service.dart';
import 'package:clientvelo_app/ui/features/campaigns/campaigns_view_model.dart';
import 'package:clientvelo_app/ui/features/leads/leads_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('Offline-first repositories & API sync', () {
    test('ApiService sends X-CV-Token and parses leads', () async {
      final mockClient = MockClient((req) async {
        expect(req.headers['X-CV-Token'], 'secret-token');
        if (req.url.path == '/api/leads') {
          return http.Response(
            jsonEncode({
              'leads': [
                {
                  'id': 'ld_remote_1',
                  'businessName': 'Remote Aruba Cars',
                  'category': 'Car Rental',
                  'city': 'Aruba',
                  'workflowStatus': 'qualified',
                  'qualificationScore': 94,
                  'createdAt': '2026-12-11T09:00:00Z',
                }
              ],
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final api = ApiService(
        baseUrl: 'http://127.0.0.1:3000',
        sessionToken: 'secret-token',
        client: mockClient,
      );
      final cache = LocalCacheService();
      final repo = LeadRepository(api: api, cache: cache);

      final result = await repo.loadLeads();
      expect(result.fromCache, isFalse);
      expect(result.leads.length, 1);
      expect(result.leads.first.businessName, 'Remote Aruba Cars');
      expect(cache.getCachedLeads().length, 1);
    });

    test('Offline campaign creation queues mutation and syncs on reconnect',
        () async {
      var postedToServer = false;
      final mockClient = MockClient((req) async {
        if (req.url.path == '/api/campaigns' && req.method == 'POST') {
          postedToServer = true;
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'campaign': {
                'id': 'cmp_synced_1',
                ...body,
                'sentCount': 0,
                'repliedCount': 0,
                'bouncedCount': 0,
                'isActive': true,
                'createdAt': '2026-12-11T10:00:00Z',
              }
            }),
            201,
          );
        }
        return http.Response(jsonEncode({'campaigns': []}), 200);
      });

      final api = ApiService(sessionToken: '', client: mockClient);
      final cache = LocalCacheService();
      final repo = CampaignRepository(api: api, cache: cache);

      // Create while offline (empty token)
      final (created, syncedOnline) = await repo.createCampaign(
        name: 'Offline Sprint',
        niche: 'Car Rental',
        city: 'Aruba',
        targetLeads: 10,
        sendIntervalMinutes: 5,
      );
      expect(syncedOnline, isFalse);
      expect(created.name, 'Offline Sprint');
      expect(cache.getPendingSyncItems().length, 1);

      // Reconnect with token & sync pending items
      api.updateConfig(sessionToken: 'live-token');
      final drained = await repo.syncPendingItems();
      expect(drained, 1);
      expect(postedToServer, isTrue);
      expect(cache.getPendingSyncItems(), isEmpty);
    });
  });

  group('ViewModels & Tier Gating', () {
    test('LeadsViewModel blocks score filter on Free tier and allows on Pro',
        () async {
      final vm = LeadsViewModel(
        repository: LeadRepository(
          api: ApiService(),
          cache: LocalCacheService(),
        ),
      );
      await vm.loadLeads();

      final freeAllowed = vm.setMinScoreFilter(80, SubscriptionTier.free);
      expect(freeAllowed, isFalse);
      expect(vm.minScoreFilter, 0);

      final proAllowed = vm.setMinScoreFilter(80, SubscriptionTier.pro);
      expect(proAllowed, isTrue);
      expect(vm.filteredLeads.every((l) => (l.qualificationScore ?? 0) >= 80),
          isTrue);
    });

    test('CampaignsViewModel enforces Free Plan 2-active-campaign limit',
        () async {
      final vm = CampaignsViewModel(
        repository: CampaignRepository(
          api: ApiService(),
          cache: LocalCacheService(),
        ),
      );
      await vm.loadCampaigns();

      // MockData already has 2 active campaigns
      expect(vm.canCreateCampaign(SubscriptionTier.free), isFalse);
      expect(vm.canCreateCampaign(SubscriptionTier.pro), isTrue);

      final (_, _, tierError) = await vm.createCampaign(
        name: 'Blocked Free Campaign',
        niche: 'HVAC',
        city: 'Miami',
        targetLeads: 10,
        sendIntervalMinutes: 5,
        tier: SubscriptionTier.free,
      );
      expect(tierError, isNotNull);
    });
  });

  group('WebSocket & Notification Service', () {
    test('builds ws:// URI with token and emits in-app alert notifications',
        () async {
      final ws = WebSocketService();
      final uri = ws.buildWsUri('http://127.0.0.1:3000', 'abc123');
      expect(uri.scheme, 'ws');
      expect(uri.path, '/ws');
      expect(uri.queryParameters['token'], 'abc123');

      final notifications = NotificationService();
      final received = <RealtimeEvent>[];
      final sub = notifications.inAppAlerts.listen(received.add);

      await notifications.showEventNotification(
        RealtimeEvent(
          id: 'e1',
          type: 'lead_replied',
          title: 'Hot Reply',
          message: 'Aruba Royal replied!',
          timestamp: DateTime.now(),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(received.length, 1);
      expect(received.first.title, 'Hot Reply');

      await sub.cancel();
      await notifications.dispose();
      await ws.dispose();
    });
  });
}
