import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';
import '../../entities/notification_entity.dart';
import '../../repositories/notifications_repository.dart';

class GetNotificationsUseCase {
  final NotificationsRepository repository;

  GetNotificationsUseCase(this.repository);

  Future<Either<Failure, NotificationInboxEntity>> call({int limit = 30}) {
    return repository.getNotifications(limit: limit);
  }
}
