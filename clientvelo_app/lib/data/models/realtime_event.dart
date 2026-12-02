/// Real-time event received from WebSocket or local trigger.
class RealtimeEvent {
  final String id;
  final String type;
  final String title;
  final String message;
  final DateTime timestamp;
  final Map<String, dynamic> data;
  final bool isRead;

  const RealtimeEvent({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.timestamp,
    this.data = const {},
    this.isRead = false,
  });

  RealtimeEvent copyWith({bool? isRead}) {
    return RealtimeEvent(
      id: id,
      type: type,
      title: title,
      message: message,
      timestamp: timestamp,
      data: data,
      isRead: isRead ?? this.isRead,
    );
  }

  factory RealtimeEvent.fromJson(Map<String, dynamic> json) {
    final tsRaw = json['timestamp']?.toString();
    return RealtimeEvent(
      id: json['id']?.toString() ??
          'evt_${DateTime.now().microsecondsSinceEpoch}',
      type: json['type']?.toString() ?? 'info',
      title: json['title']?.toString() ?? 'ClientVelo Update',
      message: json['message']?.toString() ?? '',
      timestamp:
          tsRaw != null ? (DateTime.tryParse(tsRaw) ?? DateTime.now()) : DateTime.now(),
      data: (json['data'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
  }
}
