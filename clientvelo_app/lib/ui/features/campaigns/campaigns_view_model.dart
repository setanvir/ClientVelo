import 'package:flutter/foundation.dart';
import '../../../data/models/campaign_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/campaign_repository.dart';

/// ViewModel for Campaign Tracker and validated campaign creation with tier gating.
class CampaignsViewModel extends ChangeNotifier {
  final CampaignRepository _repository;

  List<Campaign> _campaigns = [];
  bool _isLoading = false;
  bool _fromCache = true;

  CampaignsViewModel({required CampaignRepository repository})
      : _repository = repository;

  List<Campaign> get campaigns => List.unmodifiable(_campaigns);
  bool get isLoading => _isLoading;
  bool get fromCache => _fromCache;

  int get activeCount => _campaigns.where((c) => c.isActive).length;
  int get totalSent => _campaigns.fold(0, (sum, c) => sum + c.sentCount);
  double get avgReplyRate {
    final totalSentCount = totalSent;
    if (totalSentCount == 0) return 0;
    final totalReplied = _campaigns.fold(0, (sum, c) => sum + c.repliedCount);
    return (totalReplied / totalSentCount) * 100;
  }

  Future<void> loadCampaigns() async {
    _isLoading = true;
    notifyListeners();
    try {
      final result = await _repository.loadCampaigns();
      _campaigns = result.campaigns;
      _fromCache = result.fromCache;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool canCreateCampaign(SubscriptionTier tier) {
    final limits = TierLimits.forTier(tier);
    return activeCount < limits.maxActiveCampaigns;
  }

  Future<(Campaign? campaign, bool syncedOnline, String? tierError)>
      createCampaign({
    required String name,
    required String niche,
    required String city,
    required int targetLeads,
    required int sendIntervalMinutes,
    required SubscriptionTier tier,
  }) async {
    if (!canCreateCampaign(tier)) {
      final maxActive = TierLimits.forTier(tier).maxActiveCampaigns;
      return (
        null,
        false,
        'Free Plan allows at most $maxActive active campaigns. Upgrade to Pro for unlimited campaigns.',
      );
    }

    final (created, syncedOnline) = await _repository.createCampaign(
      name: name,
      niche: niche,
      city: city,
      targetLeads: targetLeads,
      sendIntervalMinutes: sendIntervalMinutes,
    );
    _campaigns = [created, ..._campaigns];
    notifyListeners();
    return (created, syncedOnline, null);
  }
}
