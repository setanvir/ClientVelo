/// Daily outreach metric point for analytics chart.
class DailyOutreachPoint {
  final String dayLabel;
  final int sent;
  final int replies;

  const DailyOutreachPoint({
    required this.dayLabel,
    required this.sent,
    required this.replies,
  });
}

/// Dashboard summary metrics.
class DashboardMetrics {
  final int totalLeads;
  final int emailsSent;
  final int replies;
  final int activeCampaigns;
  final double replyRate;
  final double bounceRate;
  final List<DailyOutreachPoint> weeklyTrend;

  const DashboardMetrics({
    required this.totalLeads,
    required this.emailsSent,
    required this.replies,
    required this.activeCampaigns,
    required this.replyRate,
    required this.bounceRate,
    required this.weeklyTrend,
  });

  factory DashboardMetrics.fromOverviewJson(
    Map<String, dynamic> json, {
    List<DailyOutreachPoint> fallbackTrend = const [],
  }) {
    final stats = (json['stats'] as Map<String, dynamic>?) ?? json;
    return DashboardMetrics(
      totalLeads: (stats['totalLeads'] as num?)?.toInt() ?? 0,
      emailsSent: (stats['sent'] as num?)?.toInt() ?? 0,
      replies: (stats['replied'] as num?)?.toInt() ?? 0,
      activeCampaigns: (stats['activeCampaigns'] as num?)?.toInt() ?? 0,
      replyRate: (stats['replyRate'] as num?)?.toDouble() ?? 0.0,
      bounceRate: (stats['bounceRate'] as num?)?.toDouble() ?? 0.0,
      weeklyTrend: fallbackTrend,
    );
  }
}
