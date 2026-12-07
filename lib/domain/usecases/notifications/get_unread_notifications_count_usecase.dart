import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';
import '../../entities/notification_entity.dart';
import '../../repositories/notifications_repository.dart';

class GetUnreadNotificationsCountUseCase {
  final NotificationsRepository repository;

  GetUnreadNotificationsCountUseCase(this.repository);

  Future<Either<Failure, NotificationUnreadCountEntity>> call() {
    return repository.getUnreadCount();
  }
}
