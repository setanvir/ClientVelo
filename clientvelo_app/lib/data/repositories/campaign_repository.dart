import '../models/campaign_model.dart';
import '../models/mock_data.dart';
import '../models/sync_queue_item.dart';
import '../services/api_service.dart';
import '../services/local_cache_service.dart';

class CampaignLoadResult {
  final List<Campaign> campaigns;
  final bool fromCache;

  const CampaignLoadResult({
    required this.campaigns,
    required this.fromCache,
  });
}

/// Offline-first repository for outreach campaigns.
class CampaignRepository {
  final ApiService _api;
  final LocalCacheService _cache;

  CampaignRepository({
    required ApiService api,
    required LocalCacheService cache,
  })  : _api = api,
        _cache = cache;

  bool get _canCallApi => _api.sessionToken.trim().isNotEmpty;

  Future<CampaignLoadResult> loadCampaigns() async {
    if (_canCallApi) {
      try {
        await syncPendingItems();
        final remote = await _api.fetchCampaigns();
        if (remote.isNotEmpty) {
          await _cache.saveCampaigns(remote);
          return CampaignLoadResult(campaigns: remote, fromCache: false);
        }
      } catch (_) {
        // Fall through to cached campaigns
      }
    }

    final cached = _ensureSeededCache();
    return CampaignLoadResult(campaigns: cached, fromCache: true);
  }

  List<Campaign> _ensureSeededCache() {
    final cached = _cache.getCachedCampaigns();
    if (cached.isNotEmpty) return cached;
    _cache.saveCampaigns(MockData.campaigns);
    return List<Campaign>.from(MockData.campaigns);
  }

  Future<(Campaign, bool)> createCampaign({
    required String name,
    required String niche,
    required String city,
    required int targetLeads,
    required int sendIntervalMinutes,
    String sendWindowStart = '09:00',
    String sendWindowEnd = '17:00',
  }) async {
    if (_canCallApi) {
      try {
        final created = await _api.createCampaign(
          name: name,
          niche: niche,
          city: city,
          targetLeads: targetLeads,
          sendIntervalMinutes: sendIntervalMinutes,
          sendWindowStart: sendWindowStart,
          sendWindowEnd: sendWindowEnd,
        );
        final list = [created, ..._ensureSeededCache()];
        await _cache.saveCampaigns(list);
        return (created, true);
      } catch (_) {}
    }

    // Offline creation: save to Hive cache & enqueue for background sync
    final local = Campaign(
      id: 'local_cmp_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      niche: niche,
      city: city,
      totalLeads: targetLeads,
      sendIntervalMinutes: sendIntervalMinutes,
      sendWindowStart: sendWindowStart,
      sendWindowEnd: sendWindowEnd,
      startedAt: DateTime.now(),
      isActive: true,
    );

    final updated = [local, ..._ensureSeededCache()];
    await _cache.saveCampaigns(updated);
    await _cache.enqueueSyncItem(
      SyncQueueItem(
        id: 'sync_cmp_${DateTime.now().microsecondsSinceEpoch}',
        action: 'create_campaign',
        payload: {
          'name': name,
          'niche': niche,
          'city': city,
          'targetLeads': targetLeads,
          'sendIntervalMinutes': sendIntervalMinutes,
          'sendWindowStart': sendWindowStart,
          'sendWindowEnd': sendWindowEnd,
        },
        queuedAt: DateTime.now(),
      ),
    );
    return (local, false);
  }

  Future<int> syncPendingItems() async {
    if (!_canCallApi) return 0;
    final items = _cache.getPendingSyncItems();
    var syncedCount = 0;

    for (final item in items) {
      if (item.action != 'create_campaign') continue;
      try {
        await _api.createCampaign(
          name: item.payload['name']?.toString() ?? 'Offline Campaign',
          niche: item.payload['niche']?.toString() ?? 'Car Rental',
          city: item.payload['city']?.toString() ?? 'Aruba',
          targetLeads: (item.payload['targetLeads'] as num?)?.toInt() ?? 10,
          sendIntervalMinutes:
              (item.payload['sendIntervalMinutes'] as num?)?.toInt() ?? 5,
          sendWindowStart:
              item.payload['sendWindowStart']?.toString() ?? '09:00',
          sendWindowEnd: item.payload['sendWindowEnd']?.toString() ?? '17:00',
        );
        await _cache.removeSyncItem(item.id);
        syncedCount++;
      } catch (_) {
        break;
      }
    }
    return syncedCount;
  }
}
