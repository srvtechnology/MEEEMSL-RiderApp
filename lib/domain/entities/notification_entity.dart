import 'package:equatable/equatable.dart';

enum NotificationType { order, earnings, payment, system, safety }

class NotificationEntity extends Equatable {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime timestamp;
  final bool isRead;
  final String? rawType;
  final String? link;
  final DateTime? readAt;
  final Map<String, dynamic>? metadata;

  const NotificationEntity({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.timestamp,
    this.isRead = false,
    this.rawType,
    this.link,
    this.readAt,
    this.metadata,
  });

  bool get isPaymentLockNotification {
    final normalized = rawType?.toUpperCase() ?? '';
    return normalized == 'PAYMENT_CHANGE_APPROVED' ||
        normalized == 'PAYMENT_CHANGE_REJECTED' ||
        normalized == 'PAYMENT_DETAILS_UPDATED' ||
        metadata?['screen']?.toString() == 'settings_payment';
  }

  NotificationEntity copyWith({
    String? id,
    String? title,
    String? message,
    NotificationType? type,
    DateTime? timestamp,
    bool? isRead,
    String? rawType,
    String? link,
    DateTime? readAt,
    Map<String, dynamic>? metadata,
  }) {
    return NotificationEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      rawType: rawType ?? this.rawType,
      link: link ?? this.link,
      readAt: readAt ?? this.readAt,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        message,
        type,
        timestamp,
        isRead,
        rawType,
        link,
        readAt,
        metadata,
      ];
}

class NotificationInboxEntity extends Equatable {
  final List<NotificationEntity> notifications;
  final int unreadCount;

  const NotificationInboxEntity({
    this.notifications = const [],
    this.unreadCount = 0,
  });

  @override
  List<Object?> get props => [notifications, unreadCount];
}

class NotificationUnreadCountEntity extends Equatable {
  final int unreadCount;
  final int inAppUnreadCount;
  final bool hasCritical;

  const NotificationUnreadCountEntity({
    this.unreadCount = 0,
    this.inAppUnreadCount = 0,
    this.hasCritical = false,
  });

  @override
  List<Object?> get props => [unreadCount, inAppUnreadCount, hasCritical];
}
