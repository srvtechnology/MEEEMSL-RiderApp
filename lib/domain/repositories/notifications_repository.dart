import 'package:dartz/dartz.dart';
import '../../core/error/failures.dart';
import '../entities/notification_entity.dart';

abstract class NotificationsRepository {
  Future<Either<Failure, NotificationInboxEntity>> getNotifications({int limit = 30});
  Future<Either<Failure, int>> markAsRead({String? id, bool markAll = false});
  Future<Either<Failure, NotificationUnreadCountEntity>> getUnreadCount();
}
