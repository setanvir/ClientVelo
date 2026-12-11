import 'dart:convert';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/campaign_model.dart';
import '../models/lead_model.dart';
import '../models/sync_queue_item.dart';

/// Offline-first local database cache backed by Hive CE + SharedPreferences,
/// with an automatic in-memory fallback for unit/widget tests.
class LocalCacheService {
  static const _leadsBoxName = 'cv_leads';
  static const _campaignsBoxName = 'cv_campaigns';
  static const _syncQueueBoxName = 'cv_sync_queue';
  static const _settingsBoxName = 'cv_settings';

  Box<String>? _leadsBox;
  Box<String>? _campaignsBox;
  Box<String>? _syncQueueBox;
  Box<String>? _settingsBox;
  SharedPreferences? _prefs;

  // In-memory fallback stores (used automatically in headless tests)
  final Map<String, String> _memLeads = {};
  final Map<String, String> _memCampaigns = {};
  final Map<String, String> _memSyncQueue = {};
  final Map<String, String> _memSettings = {};

  bool _hiveReady = false;
  bool get isHiveInitialized => _hiveReady;

  Future<void> init() async {
    if (_hiveReady) return;
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {}
    try {
      await Hive.initFlutter();
      _leadsBox = await Hive.openBox<String>(_leadsBoxName);
      _campaignsBox = await Hive.openBox<String>(_campaignsBoxName);
      _syncQueueBox = await Hive.openBox<String>(_syncQueueBoxName);
      _settingsBox = await Hive.openBox<String>(_settingsBoxName);
      _hiveReady = true;
    } catch (_) {
      _hiveReady = false;
    }
  }

  // ─── Leads Cache ──────────────────────────────────────────────────────────

  Future<void> saveLeads(List<Lead> leads) async {
    if (_hiveReady && _leadsBox != null) {
      await _leadsBox!.clear();
      final map = <String, String>{
        for (final lead in leads) lead.id: jsonEncode(lead.toJson()),
      };
      await _leadsBox!.putAll(map);
    } else {
      _memLeads
        ..clear()
        ..addAll({
          for (final lead in leads) lead.id: jsonEncode(lead.toJson()),
        });
    }
  }

  List<Lead> getCachedLeads() {
    final values = (_hiveReady && _leadsBox != null)
        ? _leadsBox!.values
        : _memLeads.values;
    final list = <Lead>[];
    for (final raw in values) {
      try {
        final json = jsonDecode(raw);
        if (json is Map<String, dynamic>) {
          list.add(Lead.fromJson(json));
        }
      } catch (_) {}
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // ─── Campaigns Cache ──────────────────────────────────────────────────────

  Future<void> saveCampaigns(List<Campaign> campaigns) async {
    if (_hiveReady && _campaignsBox != null) {
      await _campaignsBox!.clear();
      final map = <String, String>{
        for (final c in campaigns) c.id: jsonEncode(c.toJson()),
      };
      await _campaignsBox!.putAll(map);
    } else {
      _memCampaigns
        ..clear()
        ..addAll({
          for (final c in campaigns) c.id: jsonEncode(c.toJson()),
        });
    }
  }

  List<Campaign> getCachedCampaigns() {
    final values = (_hiveReady && _campaignsBox != null)
        ? _campaignsBox!.values
        : _memCampaigns.values;
    final list = <Campaign>[];
    for (final raw in values) {
      try {
        final json = jsonDecode(raw);
        if (json is Map<String, dynamic>) {
          list.add(Campaign.fromJson(json));
        }
      } catch (_) {}
    }
    list.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return list;
  }

  // ─── Offline Sync Queue ───────────────────────────────────────────────────

  Future<void> enqueueSyncItem(SyncQueueItem item) async {
    final encoded = jsonEncode(item.toJson());
    if (_hiveReady && _syncQueueBox != null) {
      await _syncQueueBox!.put(item.id, encoded);
    } else {
      _memSyncQueue[item.id] = encoded;
    }
  }

  List<SyncQueueItem> getPendingSyncItems() {
    final values = (_hiveReady && _syncQueueBox != null)
        ? _syncQueueBox!.values
        : _memSyncQueue.values;
    final list = <SyncQueueItem>[];
    for (final raw in values) {
      try {
        final json = jsonDecode(raw);
        if (json is Map<String, dynamic>) {
          list.add(SyncQueueItem.fromJson(json));
        }
      } catch (_) {}
    }
    list.sort((a, b) => a.queuedAt.compareTo(b.queuedAt));
    return list;
  }

  Future<void> removeSyncItem(String id) async {
    if (_hiveReady && _syncQueueBox != null) {
      await _syncQueueBox!.delete(id);
    } else {
      _memSyncQueue.remove(id);
    }
  }

  // ─── Settings Persistence ─────────────────────────────────────────────────

  Future<void> setSetting(String key, String value) async {
    await _prefs?.setString('cv_$key', value);
    if (_hiveReady && _settingsBox != null) {
      await _settingsBox!.put(key, value);
    } else {
      _memSettings[key] = value;
    }
  }

  String? getSetting(String key) {
    final prefVal = _prefs?.getString('cv_$key');
    if (prefVal != null) return prefVal;
    if (_hiveReady && _settingsBox != null) {
      return _settingsBox!.get(key);
    }
    return _memSettings[key];
  }

  Future<void> clearAllData() async {
    if (_hiveReady) {
      await _leadsBox?.clear();
      await _campaignsBox?.clear();
      await _syncQueueBox?.clear();
    } else {
      _memLeads.clear();
      _memCampaigns.clear();
      _memSyncQueue.clear();
    }
  }
}
