import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../domain/entities/notification_entity.dart';
import '../../../../domain/usecases/notifications/get_notifications_usecase.dart';
import '../../../../domain/usecases/notifications/mark_notification_read_usecase.dart';
import '../../../routes/app_routes.dart';
import '../../main_layout/controllers/main_layout_controller.dart';
import '../../profile/controllers/profile_controller.dart';

class NotificationsController extends GetxController {
  final GetNotificationsUseCase? _getNotificationsUseCase;
  final MarkNotificationReadUseCase? _markNotificationReadUseCase;

  NotificationsController({
    GetNotificationsUseCase? getNotificationsUseCase,
    MarkNotificationReadUseCase? markNotificationReadUseCase,
  })  : _getNotificationsUseCase = getNotificationsUseCase,
        _markNotificationReadUseCase = markNotificationReadUseCase;

  GetNotificationsUseCase? get getNotificationsUseCase =>
      _getNotificationsUseCase ??
      (Get.isRegistered<GetNotificationsUseCase>()
          ? Get.find<GetNotificationsUseCase>()
          : null);

  MarkNotificationReadUseCase? get markNotificationReadUseCase =>
      _markNotificationReadUseCase ??
      (Get.isRegistered<MarkNotificationReadUseCase>()
          ? Get.find<MarkNotificationReadUseCase>()
          : null);

  final notifications = <NotificationEntity>[].obs;
  final unreadCount = 0.obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  Future<void> loadNotifications({int limit = 30, bool showLoading = true}) async {
    final useCase = getNotificationsUseCase;
    if (useCase == null) return;

    if (showLoading) {
      isLoading.value = true;
    }
    errorMessage.value = null;

    final result = await useCase(limit: limit);
    if (showLoading) {
      isLoading.value = false;
    }

    result.fold(
      (failure) {
        errorMessage.value = failure.message;
      },
      (inbox) {
        notifications.assignAll(inbox.notifications);
        unreadCount.value = inbox.unreadCount;
        _syncGlobalUnreadCount(inbox.unreadCount);
      },
    );
  }

  Future<void> markAsRead(NotificationEntity item) async {
    if (item.isRead || item.id.isEmpty) return;

    final index = notifications.indexWhere((n) => n.id == item.id);
    if (index >= 0) {
      notifications[index] = item.copyWith(
        isRead: true,
        readAt: DateTime.now(),
      );
      if (unreadCount.value > 0) {
        unreadCount.value = unreadCount.value - 1;
        _syncGlobalUnreadCount(unreadCount.value);
      }
    }

    final useCase = markNotificationReadUseCase;
    if (useCase == null) return;

    final result = await useCase(id: item.id);
    result.fold(
      (_) => null,
      (serverUnreadCount) {
        unreadCount.value = serverUnreadCount;
        _syncGlobalUnreadCount(serverUnreadCount);
      },
    );
  }

  Future<void> markAllAsRead() async {
    if (notifications.isEmpty) return;

    final useCase = markNotificationReadUseCase;
    if (useCase == null) {
      notifications.assignAll(
        notifications.map((n) => n.copyWith(isRead: true, readAt: DateTime.now())).toList(),
      );
      unreadCount.value = 0;
      _syncGlobalUnreadCount(0);
      return;
    }

    final result = await useCase(markAll: true);
    result.fold(
      (failure) {
        Get.snackbar(
          'Notifications',
          failure.message,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (serverUnreadCount) {
        notifications.assignAll(
          notifications.map((n) => n.copyWith(isRead: true, readAt: DateTime.now())).toList(),
        );
        unreadCount.value = serverUnreadCount;
        _syncGlobalUnreadCount(serverUnreadCount);
        Get.snackbar(
          'Notifications',
          'All notifications marked as read',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFE8F8EE),
        );
      },
    );
  }

  Future<void> onNotificationTap(NotificationEntity item) async {
    await markAsRead(item);

    if (item.isPaymentLockNotification) {
      if (Get.isRegistered<ProfileController>()) {
        Get.find<ProfileController>().loadPaymentChangeRequest();
      }
      Get.toNamed(AppRoutes.payoutInfo);
    }
  }

  void _syncGlobalUnreadCount(int count) {
    if (Get.isRegistered<MainLayoutController>()) {
      Get.find<MainLayoutController>().unreadNotificationsCount.value = count;
    }
  }
}
