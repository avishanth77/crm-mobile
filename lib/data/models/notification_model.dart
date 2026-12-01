class AppNotification {
  final int id;
  final String notificationType;
  final String title;
  final String message;
  final String? entityType;
  final String? entityId;
  final String priority;
  final bool isRead;
  final String createdAt;

  const AppNotification({
    required this.id,
    required this.notificationType,
    required this.title,
    required this.message,
    this.entityType,
    this.entityId,
    this.priority = 'NORMAL',
    this.isRead = false,
    required this.createdAt,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      notificationType: notificationType,
      title: title,
      message: message,
      entityType: entityType,
      entityId: entityId,
      priority: priority,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      return lower == 'true' || lower == '1' || lower == 'yes';
    }
    return false;
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final entityIdRaw = json['entity_id'] ?? json['lead_id'];
    final rawMessage =
        json['message'] ?? json['body'] ?? json['description'] ?? '';
    return AppNotification(
      id: _parseInt(json['id']),
      notificationType:
          (json['notification_type'] ?? json['type'] ?? 'SYSTEM')
              .toString()
              .toUpperCase(),
      title: (json['title'] ?? '').toString(),
      message: rawMessage.toString(),
      entityType: json['entity_type']?.toString().trim(),
      entityId: entityIdRaw?.toString(),
      priority: (json['priority'] ?? 'NORMAL').toString().toUpperCase(),
      isRead: _parseBool(json['is_read'] ?? json['read']),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
