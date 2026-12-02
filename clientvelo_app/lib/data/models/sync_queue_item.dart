/// Queued offline mutation waiting for background sync upon reconnection.
class SyncQueueItem {
  final String id;
  final String action; // 'create_campaign' | 'discover_leads' | 'mark_replied'
  final Map<String, dynamic> payload;
  final DateTime queuedAt;

  const SyncQueueItem({
    required this.id,
    required this.action,
    required this.payload,
    required this.queuedAt,
  });

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) {
    return SyncQueueItem(
      id: json['id']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      payload: (json['payload'] as Map?)?.cast<String, dynamic>() ?? const {},
      queuedAt: DateTime.tryParse(json['queuedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'action': action,
        'payload': payload,
        'queuedAt': queuedAt.toIso8601String(),
      };
}
