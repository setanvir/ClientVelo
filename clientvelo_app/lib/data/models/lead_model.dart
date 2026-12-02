/// Lead status in the outreach pipeline.
enum LeadStatus {
  discovered,
  enriched,
  validated,
  qualified,
  needsReview,
  approved,
  drafted,
  sent,
  replied,
  bounced,
  optedOut,
  skipped;

  String get label => switch (this) {
        LeadStatus.discovered => 'New',
        LeadStatus.enriched => 'Enriched',
        LeadStatus.validated => 'Validated',
        LeadStatus.qualified => 'Qualified',
        LeadStatus.needsReview => 'Needs Review',
        LeadStatus.approved => 'Approved',
        LeadStatus.drafted => 'Drafted',
        LeadStatus.sent => 'Sent',
        LeadStatus.replied => 'Replied',
        LeadStatus.bounced => 'Bounced',
        LeadStatus.optedOut => 'Opted Out',
        LeadStatus.skipped => 'Skipped',
      };

  static LeadStatus fromApi(String? value) {
    return switch (value) {
      'new' || 'discovered' => LeadStatus.discovered,
      'enriched' => LeadStatus.enriched,
      'validated' => LeadStatus.validated,
      'qualified' => LeadStatus.qualified,
      'needs_review' => LeadStatus.needsReview,
      'approved' => LeadStatus.approved,
      'drafted' => LeadStatus.drafted,
      'sent' => LeadStatus.sent,
      'replied' => LeadStatus.replied,
      'bounced' => LeadStatus.bounced,
      'opted_out' => LeadStatus.optedOut,
      'skipped' => LeadStatus.skipped,
      _ => LeadStatus.discovered,
    };
  }

  String toApi() {
    return switch (this) {
      LeadStatus.discovered => 'new',
      LeadStatus.enriched => 'enriched',
      LeadStatus.validated => 'validated',
      LeadStatus.qualified => 'qualified',
      LeadStatus.needsReview => 'needs_review',
      LeadStatus.approved => 'approved',
      LeadStatus.drafted => 'drafted',
      LeadStatus.sent => 'sent',
      LeadStatus.replied => 'replied',
      LeadStatus.bounced => 'bounced',
      LeadStatus.optedOut => 'opted_out',
      LeadStatus.skipped => 'skipped',
    };
  }
}

/// Business lead domain & API model.
class Lead {
  final String id;
  final String businessName;
  final String category;
  final String city;
  final String? email;
  final String? phone;
  final String? website;
  final String? contactChannel;
  final String? primaryIssue;
  final LeadStatus status;
  final DateTime createdAt;
  final double? qualificationScore;

  const Lead({
    required this.id,
    required this.businessName,
    required this.category,
    required this.city,
    this.email,
    this.phone,
    this.website,
    this.contactChannel,
    this.primaryIssue,
    this.status = LeadStatus.discovered,
    required this.createdAt,
    this.qualificationScore,
  });

  Lead copyWith({
    String? id,
    String? businessName,
    String? category,
    String? city,
    String? email,
    String? phone,
    String? website,
    String? contactChannel,
    String? primaryIssue,
    LeadStatus? status,
    DateTime? createdAt,
    double? qualificationScore,
  }) {
    return Lead(
      id: id ?? this.id,
      businessName: businessName ?? this.businessName,
      category: category ?? this.category,
      city: city ?? this.city,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      website: website ?? this.website,
      contactChannel: contactChannel ?? this.contactChannel,
      primaryIssue: primaryIssue ?? this.primaryIssue,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      qualificationScore: qualificationScore ?? this.qualificationScore,
    );
  }

  factory Lead.fromJson(Map<String, dynamic> json) {
    final rawScore = json['qualificationScore'];
    final score = rawScore is num ? rawScore.toDouble() : null;
    final createdRaw = json['createdAt']?.toString();
    return Lead(
      id: json['id']?.toString() ?? '',
      businessName: json['businessName']?.toString() ?? 'Unknown Business',
      category: json['category']?.toString() ?? 'General',
      city: json['city']?.toString() ?? 'Unknown',
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      website: (json['websiteUrl'] ?? json['website'])?.toString(),
      contactChannel: json['contactChannel']?.toString(),
      primaryIssue: json['primaryIssue']?.toString(),
      status: LeadStatus.fromApi(
        (json['workflowStatus'] ?? json['status'])?.toString(),
      ),
      createdAt: createdRaw != null
          ? (DateTime.tryParse(createdRaw) ?? DateTime.now())
          : DateTime.now(),
      qualificationScore: score,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'businessName': businessName,
        'category': category,
        'city': city,
        'email': email,
        'phone': phone,
        'websiteUrl': website,
        'contactChannel': contactChannel,
        'primaryIssue': primaryIssue,
        'workflowStatus': status.toApi(),
        'createdAt': createdAt.toIso8601String(),
        'qualificationScore': qualificationScore,
      };
}
