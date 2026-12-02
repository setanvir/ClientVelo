/// Subscription tier for Free vs. Pro plan gating.
enum SubscriptionTier { free, pro }

/// Tier-based capability limits enforced in UI and state.
class TierLimits {
  final int maxDiscoverPerRun;
  final int maxActiveCampaigns;
  final int dailyEmailCap;
  final int maxFreeCsvExports;
  final bool allowAdvancedFilters;
  final bool allowPriorityQueue;

  const TierLimits({
    required this.maxDiscoverPerRun,
    required this.maxActiveCampaigns,
    required this.dailyEmailCap,
    required this.maxFreeCsvExports,
    required this.allowAdvancedFilters,
    required this.allowPriorityQueue,
  });

  static const free = TierLimits(
    maxDiscoverPerRun: 10,
    maxActiveCampaigns: 2,
    dailyEmailCap: 15,
    maxFreeCsvExports: 10,
    allowAdvancedFilters: false,
    allowPriorityQueue: false,
  );

  static const pro = TierLimits(
    maxDiscoverPerRun: 50,
    maxActiveCampaigns: 999,
    dailyEmailCap: 200,
    maxFreeCsvExports: 999999,
    allowAdvancedFilters: true,
    allowPriorityQueue: true,
  );

  static TierLimits forTier(SubscriptionTier tier) =>
      tier == SubscriptionTier.pro ? pro : free;
}

/// User profile with subscription tier.
class UserProfile {
  final String id;
  final String name;
  final String email;
  final SubscriptionTier tier;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.tier = SubscriptionTier.free,
  });

  bool get isPro => tier == SubscriptionTier.pro;
  TierLimits get limits => TierLimits.forTier(tier);

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'CV';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({SubscriptionTier? tier}) {
    return UserProfile(
      id: id,
      name: name,
      email: email,
      tier: tier ?? this.tier,
    );
  }

  static const mockFreeUser = UserProfile(
    id: 'usr_001',
    name: 'Mohammed Tanvir',
    email: 'tanvir@clientvelo.app',
    tier: SubscriptionTier.free,
  );

  static const mockProUser = UserProfile(
    id: 'usr_002',
    name: 'Mohammed Tanvir',
    email: 'tanvir.pro@clientvelo.app',
    tier: SubscriptionTier.pro,
  );
}
