/// Outreach campaign batch model.
class Campaign {
  final String id;
  final String name;
  final String niche;
  final String city;
  final int totalLeads;
  final int sentCount;
  final int repliedCount;
  final int bouncedCount;
  final int sendIntervalMinutes;
  final String sendWindowStart;
  final String sendWindowEnd;
  final DateTime startedAt;
  final bool isActive;

  const Campaign({
    required this.id,
    required this.name,
    this.niche = 'Car Rental',
    this.city = 'Aruba',
    required this.totalLeads,
    this.sentCount = 0,
    this.repliedCount = 0,
    this.bouncedCount = 0,
    this.sendIntervalMinutes = 5,
    this.sendWindowStart = '09:00',
    this.sendWindowEnd = '17:00',
    required this.startedAt,
    this.isActive = true,
  });

  double get progress =>
      totalLeads > 0 ? (sentCount / totalLeads).clamp(0.0, 1.0) : 0.0;

  double get replyRate =>
      sentCount > 0 ? (repliedCount / sentCount) * 100 : 0.0;

  double get bounceRate =>
      sentCount > 0 ? (bouncedCount / sentCount) * 100 : 0.0;

  factory Campaign.fromJson(Map<String, dynamic> json) {
    final createdRaw = (json['createdAt'] ?? json['startedAt'])?.toString();
    return Campaign(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Untitled Campaign',
      niche: json['niche']?.toString() ?? 'General',
      city: json['city']?.toString() ?? 'Unknown',
      totalLeads: (json['targetLeads'] ?? json['totalLeads'] as num?)?.toInt() ?? 10,
      sentCount: (json['sentCount'] as num?)?.toInt() ?? 0,
      repliedCount: (json['repliedCount'] as num?)?.toInt() ?? 0,
      bouncedCount: (json['bouncedCount'] as num?)?.toInt() ?? 0,
      sendIntervalMinutes: (json['sendIntervalMinutes'] as num?)?.toInt() ?? 5,
      sendWindowStart: json['sendWindowStart']?.toString() ?? '09:00',
      sendWindowEnd: json['sendWindowEnd']?.toString() ?? '17:00',
      startedAt: createdRaw != null
          ? (DateTime.tryParse(createdRaw) ?? DateTime.now())
          : DateTime.now(),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'niche': niche,
        'city': city,
        'targetLeads': totalLeads,
        'sentCount': sentCount,
        'repliedCount': repliedCount,
        'bouncedCount': bouncedCount,
        'sendIntervalMinutes': sendIntervalMinutes,
        'sendWindowStart': sendWindowStart,
        'sendWindowEnd': sendWindowEnd,
        'createdAt': startedAt.toIso8601String(),
        'isActive': isActive,
      };
}
