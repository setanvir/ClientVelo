import '../models/lead_model.dart';
import '../models/mock_data.dart';
import '../models/sync_queue_item.dart';
import '../services/api_service.dart';
import '../services/local_cache_service.dart';

class LeadLoadResult {
  final List<Lead> leads;
  final bool fromCache;
  final String? errorMessage;

  const LeadLoadResult({
    required this.leads,
    required this.fromCache,
    this.errorMessage,
  });
}

/// Offline-first repository combining REST API + Hive local cache + sync queue.
class LeadRepository {
  final ApiService _api;
  final LocalCacheService _cache;

  LeadRepository({
    required ApiService api,
    required LocalCacheService cache,
  })  : _api = api,
        _cache = cache;

  bool get _canCallApi => _api.sessionToken.trim().isNotEmpty;

  Future<LeadLoadResult> loadLeads() async {
    if (_canCallApi) {
      try {
        await syncPendingItems();
        final remote = await _api.fetchLeads();
        if (remote.isNotEmpty) {
          await _cache.saveLeads(remote);
          return LeadLoadResult(leads: remote, fromCache: false);
        }
      } catch (e) {
        final cached = _ensureSeededCache();
        return LeadLoadResult(
          leads: cached,
          fromCache: true,
          errorMessage: e.toString(),
        );
      }
    }

    final cached = _ensureSeededCache();
    return LeadLoadResult(leads: cached, fromCache: true);
  }

  List<Lead> _ensureSeededCache() {
    final cached = _cache.getCachedLeads();
    if (cached.isNotEmpty) return cached;
    _cache.saveLeads(MockData.leads);
    return List<Lead>.from(MockData.leads);
  }

  Future<bool> triggerDiscovery({
    required String niche,
    required String city,
    required int limit,
  }) async {
    if (_canCallApi) {
      try {
        await _api.triggerDiscovery(niche: niche, city: city, limit: limit);
        return true;
      } catch (_) {}
    }

    await _cache.enqueueSyncItem(
      SyncQueueItem(
        id: 'sync_disc_${DateTime.now().microsecondsSinceEpoch}',
        action: 'discover_leads',
        payload: {'niche': niche, 'city': city, 'limit': limit},
        queuedAt: DateTime.now(),
      ),
    );
    return false;
  }

  Future<void> markLeadReplied(String leadId) async {
    final current = _ensureSeededCache();
    final updated = current
        .map((l) => l.id == leadId ? l.copyWith(status: LeadStatus.replied) : l)
        .toList();
    await _cache.saveLeads(updated);

    if (_canCallApi) {
      try {
        await _api.markLeadReplied(leadId);
        return;
      } catch (_) {}
    }

    await _cache.enqueueSyncItem(
      SyncQueueItem(
        id: 'sync_reply_${DateTime.now().microsecondsSinceEpoch}',
        action: 'mark_replied',
        payload: {'leadId': leadId},
        queuedAt: DateTime.now(),
      ),
    );
  }

  Future<Lead> createLead(Lead lead) async {
    Lead saved = lead;
    if (_canCallApi) {
      try {
        saved = await _api.createLead(lead);
      } catch (_) {}
    }
    final list = [saved, ..._ensureSeededCache()];
    await _cache.saveLeads(list);
    return saved;
  }

  Future<Lead> updateLead(Lead lead) async {
    Lead updated = lead;
    if (_canCallApi) {
      try {
        updated = await _api.updateLead(lead);
      } catch (_) {}
    }
    final list = _ensureSeededCache()
        .map((l) => l.id == updated.id ? updated : l)
        .toList();
    await _cache.saveLeads(list);
    return updated;
  }

  Future<void> deleteLead(String leadId) async {
    if (_canCallApi) {
      try {
        await _api.deleteLead(leadId);
      } catch (_) {}
    }
    final list = _ensureSeededCache().where((l) => l.id != leadId).toList();
    await _cache.saveLeads(list);
  }

  Future<int> syncPendingItems() async {
    if (!_canCallApi) return 0;
    final items = _cache.getPendingSyncItems();
    var syncedCount = 0;

    for (final item in items) {
      try {
        if (item.action == 'discover_leads') {
          await _api.triggerDiscovery(
            niche: item.payload['niche']?.toString() ?? 'Car Rental',
            city: item.payload['city']?.toString() ?? 'Aruba',
            limit: (item.payload['limit'] as num?)?.toInt() ?? 10,
          );
          await _cache.removeSyncItem(item.id);
          syncedCount++;
        } else if (item.action == 'mark_replied') {
          final id = item.payload['leadId']?.toString() ?? '';
          if (id.isNotEmpty) {
            await _api.markLeadReplied(id);
          }
          await _cache.removeSyncItem(item.id);
          syncedCount++;
        }
      } catch (_) {
        // Stop draining on network failure; retry on next sync cycle
        break;
      }
    }
    return syncedCount;
  }
}
