import 'package:get/get.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../data/datasources/notifications_remote_datasource.dart';
import '../../../../data/repositories/notifications_repository_impl.dart';
import '../../../../domain/repositories/notifications_repository.dart';
import '../../../../domain/usecases/notifications/get_notifications_usecase.dart';
import '../../../../domain/usecases/notifications/mark_notification_read_usecase.dart';
import '../../../../domain/usecases/notifications/get_unread_notifications_count_usecase.dart';
import '../controllers/notifications_controller.dart';

class NotificationsBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<NotificationsRemoteDataSource>()) {
      Get.lazyPut<NotificationsRemoteDataSource>(
        () => NotificationsRemoteDataSourceImpl(Get.find<DioClient>()),
      );
    }
    if (!Get.isRegistered<NotificationsRepository>()) {
      Get.lazyPut<NotificationsRepository>(
        () => NotificationsRepositoryImpl(
          remoteDataSource: Get.find<NotificationsRemoteDataSource>(),
        ),
      );
    }
    if (!Get.isRegistered<GetNotificationsUseCase>()) {
      Get.lazyPut(() => GetNotificationsUseCase(Get.find<NotificationsRepository>()));
    }
    if (!Get.isRegistered<MarkNotificationReadUseCase>()) {
      Get.lazyPut(() => MarkNotificationReadUseCase(Get.find<NotificationsRepository>()));
    }
    if (!Get.isRegistered<GetUnreadNotificationsCountUseCase>()) {
      Get.lazyPut(() => GetUnreadNotificationsCountUseCase(Get.find<NotificationsRepository>()));
    }

    Get.lazyPut<NotificationsController>(
      () => NotificationsController(
        getNotificationsUseCase: Get.find<GetNotificationsUseCase>(),
        markNotificationReadUseCase: Get.find<MarkNotificationReadUseCase>(),
      ),
    );
  }
}
