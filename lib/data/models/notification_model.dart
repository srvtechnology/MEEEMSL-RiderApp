import '../../domain/entities/notification_entity.dart';

class NotificationModel extends NotificationEntity {
  const NotificationModel({
    required super.id,
    required super.title,
    required super.message,
    required super.type,
    required super.timestamp,
    super.isRead,
    super.rawType,
    super.link,
    super.readAt,
    super.metadata,
  });

  static NotificationType _mapType(String? rawType) {
    final upper = rawType?.trim().toUpperCase() ?? '';
    if (upper.startsWith('PAYMENT_') || upper.contains('PAYMENT_CHANGE')) {
      return NotificationType.payment;
    }
    if (upper.contains('PAYOUT') || upper.contains('EARNING') || upper.contains('WALLET')) {
      return NotificationType.earnings;
    }
    if (upper.contains('ORDER') || upper.contains('OFFER') || upper.contains('ASSIGN')) {
      return NotificationType.order;
    }
    if (upper.contains('SAFETY') || upper.contains('SUSPEND')) {
      return NotificationType.safety;
    }
    return NotificationType.system;
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawType = json['type']?.toString();
    final createdAtStr = json['createdAt']?.toString() ?? json['timestamp']?.toString();
    final readAtStr = json['readAt']?.toString();
    final metadataMap = json['metadata'] is Map
        ? Map<String, dynamic>.from(json['metadata'] as Map)
        : null;

    return NotificationModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Notification',
      message: json['body']?.toString() ?? json['message']?.toString() ?? '',
      type: _mapType(rawType),
      timestamp: (createdAtStr != null ? DateTime.tryParse(createdAtStr) : null) ??
          DateTime.now(),
      isRead: json['isRead'] as bool? ?? false,
      rawType: rawType,
      link: json['link']?.toString(),
      readAt: readAtStr != null ? DateTime.tryParse(readAtStr) : null,
      metadata: metadataMap,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': message,
      'type': rawType ?? type.name.toUpperCase(),
      'link': link,
      'isRead': isRead,
      'readAt': readAt?.toUtc().toIso8601String(),
      'metadata': metadata,
      'createdAt': timestamp.toUtc().toIso8601String(),
    };
  }
}

class NotificationInboxModel extends NotificationInboxEntity {
  const NotificationInboxModel({
    super.notifications,
    super.unreadCount,
  });

  factory NotificationInboxModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final list = data['notifications'];
    final notifications = list is List
        ? list
            .whereType<Map<String, dynamic>>()
            .map(NotificationModel.fromJson)
            .toList()
        : <NotificationModel>[];

    final unreadCount = (data['unread_count'] as num?)?.toInt() ??
        (data['unreadCount'] as num?)?.toInt() ??
        notifications.where((n) => !n.isRead).length;

    return NotificationInboxModel(
      notifications: notifications,
      unreadCount: unreadCount,
    );
  }
}

class NotificationUnreadCountModel extends NotificationUnreadCountEntity {
  const NotificationUnreadCountModel({
    super.unreadCount,
    super.inAppUnreadCount,
    super.hasCritical,
  });

  factory NotificationUnreadCountModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final unread = (data['unread_count'] as num?)?.toInt() ??
        (data['unreadCount'] as num?)?.toInt() ??
        0;
    final inAppUnread = (data['in_app_unread_count'] as num?)?.toInt() ??
        (data['inAppUnreadCount'] as num?)?.toInt() ??
        unread;

    return NotificationUnreadCountModel(
      unreadCount: unread,
      inAppUnreadCount: inAppUnread,
      hasCritical: data['has_critical'] as bool? ?? false,
    );
  }
}
