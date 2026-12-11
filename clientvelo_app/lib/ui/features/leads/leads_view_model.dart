import 'package:flutter/foundation.dart';
import '../../../data/models/lead_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/lead_repository.dart';
import '../../../data/services/export_helper.dart';

/// ViewModel for Lead Discovery list, search, Pro-tier filters, and discovery jobs.
class LeadsViewModel extends ChangeNotifier {
  final LeadRepository _repository;

  List<Lead> _leads = [];
  String _searchQuery = '';
  LeadStatus? _filterStatus;
  double _minScoreFilter = 0;
  bool _isLoading = false;
  bool _fromCache = true;
  String? _statusMessage;

  LeadsViewModel({required LeadRepository repository})
      : _repository = repository;

  List<Lead> get allLeads => List.unmodifiable(_leads);
  String get searchQuery => _searchQuery;
  LeadStatus? get filterStatus => _filterStatus;
  double get minScoreFilter => _minScoreFilter;
  bool get isLoading => _isLoading;
  bool get fromCache => _fromCache;
  String? get statusMessage => _statusMessage;

  List<Lead> get filteredLeads {
    final q = _searchQuery.trim().toLowerCase();
    return _leads.where((lead) {
      final matchesSearch = q.isEmpty ||
          lead.businessName.toLowerCase().contains(q) ||
          lead.category.toLowerCase().contains(q) ||
          lead.city.toLowerCase().contains(q) ||
          (lead.email?.toLowerCase().contains(q) ?? false);
      final matchesStatus =
          _filterStatus == null || lead.status == _filterStatus;
      final score = lead.qualificationScore ?? 0;
      final matchesScore = _minScoreFilter <= 0 || score >= _minScoreFilter;
      return matchesSearch && matchesStatus && matchesScore;
    }).toList();
  }

  Future<void> loadLeads() async {
    _isLoading = true;
    notifyListeners();
    try {
      final result = await _repository.loadLeads();
      _leads = result.leads;
      _fromCache = result.fromCache;
      _statusMessage = result.errorMessage;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterStatus(LeadStatus? status) {
    _filterStatus = status;
    notifyListeners();
  }

  /// Sets minimum score filter (Pro-only feature). Returns false if blocked by Free tier.
  bool setMinScoreFilter(double minScore, SubscriptionTier tier) {
    final limits = TierLimits.forTier(tier);
    if (!limits.allowAdvancedFilters && minScore > 0) {
      return false;
    }
    _minScoreFilter = minScore;
    notifyListeners();
    return true;
  }

  void clearFilters() {
    _searchQuery = '';
    _filterStatus = null;
    _minScoreFilter = 0;
    notifyListeners();
  }

  /// Runs discovery or queues offline if disconnected.
  /// Returns null on success, or an error string if blocked by Free tier limits.
  Future<(bool sentOnline, String? tierError)> runDiscovery({
    required String niche,
    required String city,
    required int limit,
    required SubscriptionTier tier,
  }) async {
    final limits = TierLimits.forTier(tier);
    if (limit > limits.maxDiscoverPerRun) {
      return (
        false,
        'Free Plan allows up to ${limits.maxDiscoverPerRun} leads per discovery run. Upgrade to Pro for up to 50.',
      );
    }

    final sentOnline = await _repository.triggerDiscovery(
      niche: niche,
      city: city,
      limit: limit,
    );

    if (!sentOnline) {
      // Add an immediate local discovered item so offline UX reflects the action
      final localLead = Lead(
        id: 'local_${DateTime.now().microsecondsSinceEpoch}',
        businessName: '$city $niche Prospect (Queued)',
        category: niche,
        city: city,
        status: LeadStatus.discovered,
        createdAt: DateTime.now(),
        qualificationScore: 70,
      );
      _leads = [localLead, ..._leads];
      notifyListeners();
    } else {
      await loadLeads();
    }

    return (sentOnline, null);
  }

  Future<void> markAsReplied(String leadId) async {
    await _repository.markLeadReplied(leadId);
    _leads = _leads
        .map((l) => l.id == leadId ? l.copyWith(status: LeadStatus.replied) : l)
        .toList();
    notifyListeners();
  }

  Future<Lead> createLead(Lead lead) async {
    final saved = await _repository.createLead(lead);
    _leads = [saved, ..._leads];
    notifyListeners();
    return saved;
  }

  Future<Lead> updateLead(Lead lead) async {
    final updated = await _repository.updateLead(lead);
    _leads = _leads.map((l) => l.id == updated.id ? updated : l).toList();
    notifyListeners();
    return updated;
  }

  Future<void> deleteLead(String leadId) async {
    await _repository.deleteLead(leadId);
    _leads = _leads.where((l) => l.id != leadId).toList();
    notifyListeners();
  }

  /// Exports filtered leads to CSV, enforcing Free Plan max export count.
  (String? csv, String? tierError) exportCsv(SubscriptionTier tier) {
    final list = filteredLeads;
    final limits = TierLimits.forTier(tier);
    if (list.length > limits.maxFreeCsvExports) {
      return (
        null,
        'Free Plan allows exporting up to ${limits.maxFreeCsvExports} leads at once. Upgrade to Pro for unlimited CSV exports.',
      );
    }
    return (ExportHelper.toCsv(list), null);
  }
}
