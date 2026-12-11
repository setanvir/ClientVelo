import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/campaign_model.dart';
import '../models/dashboard_metrics.dart';
import '../models/lead_model.dart';
import '../models/mock_data.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() =>
      statusCode != null ? 'ApiException($statusCode): $message' : message;
}

/// REST API client for the ClientVelo Node.js/Express backend.
class ApiService {
  String baseUrl;
  String sessionToken;
  final http.Client _client;
  final Duration timeout;

  ApiService({
    this.baseUrl = 'http://127.0.0.1:3000',
    this.sessionToken = '',
    http.Client? client,
    this.timeout = const Duration(seconds: 6),
  }) : _client = client ?? http.Client();

  void updateConfig({String? baseUrl, String? sessionToken}) {
    if (baseUrl != null && baseUrl.trim().isNotEmpty) {
      this.baseUrl = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (sessionToken != null) {
      this.sessionToken = sessionToken.trim();
    }
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (sessionToken.isNotEmpty) 'X-CV-Token': sessionToken,
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final parsed = Uri.parse('$baseUrl$normalized');
    if (query == null || query.isEmpty) return parsed;
    return parsed.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _getJson(
    String path, [
    Map<String, String>? query,
  ]) async {
    try {
      final resp =
          await _client.get(_uri(path, query), headers: _headers).timeout(timeout);
      return _decodeResponse(resp);
    } on TimeoutException {
      throw const ApiException('Backend request timed out');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final resp = await _client
          .post(_uri(path), headers: _headers, body: jsonEncode(body))
          .timeout(timeout);
      return _decodeResponse(resp);
    } on TimeoutException {
      throw const ApiException('Backend request timed out');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  Future<Map<String, dynamic>> _putJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final resp = await _client
          .put(_uri(path), headers: _headers, body: jsonEncode(body))
          .timeout(timeout);
      return _decodeResponse(resp);
    } on TimeoutException {
      throw const ApiException('Backend request timed out');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  Future<Map<String, dynamic>> _deleteJson(String path) async {
    try {
      final resp =
          await _client.delete(_uri(path), headers: _headers).timeout(timeout);
      return _decodeResponse(resp);
    } on TimeoutException {
      throw const ApiException('Backend request timed out');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response resp) {
    Map<String, dynamic> decoded = {};
    if (resp.body.isNotEmpty) {
      final raw = jsonDecode(resp.body);
      if (raw is Map<String, dynamic>) {
        decoded = raw;
      }
    }
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return decoded;
    }
    final errMsg = decoded['error']?.toString() ?? 'HTTP ${resp.statusCode}';
    throw ApiException(errMsg, statusCode: resp.statusCode);
  }

  Future<bool> checkHealth() async {
    final json = await _getJson('/api/health');
    return json['status'] == 'ok';
  }

  Future<DashboardMetrics> fetchOverview() async {
    final json = await _getJson('/api/overview');
    return DashboardMetrics.fromOverviewJson(
      json,
      fallbackTrend: MockData.weeklyTrend,
    );
  }

  Future<List<Lead>> fetchLeads({
    String? status,
    String? query,
    int? minScore,
    int limit = 100,
  }) async {
    final params = <String, String>{
      'limit': '$limit',
      if (status != null && status.isNotEmpty) 'status': status,
      if (query != null && query.isNotEmpty) 'q': query,
      if (minScore != null && minScore > 0) 'minScore': '$minScore',
    };
    final json = await _getJson('/api/leads', params);
    final rawList = (json['leads'] as List?) ?? const [];
    return rawList
        .whereType<Map>()
        .map((m) => Lead.fromJson(m.cast<String, dynamic>()))
        .toList();
  }

  Future<String> triggerDiscovery({
    required String niche,
    required String city,
    required int limit,
  }) async {
    final json = await _postJson('/api/jobs', {
      'command': 'discover',
      'args': ['--niche', niche, '--city', city, '--limit', '$limit'],
    });
    final job = json['job'] as Map?;
    return job?['id']?.toString() ?? '';
  }

  Future<List<Campaign>> fetchCampaigns() async {
    final json = await _getJson('/api/campaigns');
    final rawList = (json['campaigns'] as List?) ?? const [];
    return rawList
        .whereType<Map>()
        .map((m) => Campaign.fromJson(m.cast<String, dynamic>()))
        .toList();
  }

  Future<Campaign> createCampaign({
    required String name,
    required String niche,
    required String city,
    required int targetLeads,
    required int sendIntervalMinutes,
    String sendWindowStart = '09:00',
    String sendWindowEnd = '17:00',
  }) async {
    final json = await _postJson('/api/campaigns', {
      'name': name,
      'niche': niche,
      'city': city,
      'targetLeads': targetLeads,
      'sendIntervalMinutes': sendIntervalMinutes,
      'sendWindowStart': sendWindowStart,
      'sendWindowEnd': sendWindowEnd,
    });
    final raw = (json['campaign'] as Map?)?.cast<String, dynamic>() ?? const {};
    return Campaign.fromJson(raw);
  }

  Future<void> markLeadReplied(String leadId) async {
    await _postJson('/api/leads/$leadId/reply', {});
  }

  Future<Lead> createLead(Lead lead) async {
    final json = await _postJson('/api/leads', lead.toJson());
    final raw = (json['lead'] as Map?)?.cast<String, dynamic>() ?? lead.toJson();
    return Lead.fromJson(raw);
  }

  Future<Lead> updateLead(Lead lead) async {
    final json = await _putJson('/api/leads/${lead.id}', lead.toJson());
    final raw = (json['lead'] as Map?)?.cast<String, dynamic>() ?? lead.toJson();
    return Lead.fromJson(raw);
  }

  Future<void> deleteLead(String leadId) async {
    await _deleteJson('/api/leads/$leadId');
  }

  Future<void> simulateReply({
    required String businessName,
    required String email,
  }) async {
    await _postJson('/api/events/simulate-reply', {
      'businessName': businessName,
      'email': email,
    });
  }

  void dispose() {
    _client.close();
  }
}
