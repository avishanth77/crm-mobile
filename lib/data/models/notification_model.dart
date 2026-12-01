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

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      notificationType: (json['notification_type'] ?? 'SYSTEM').toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      entityType: json['entity_type']?.toString(),
      entityId: json['entity_id']?.toString(),
      priority: (json['priority'] ?? 'NORMAL').toString(),
      isRead: json['is_read'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
