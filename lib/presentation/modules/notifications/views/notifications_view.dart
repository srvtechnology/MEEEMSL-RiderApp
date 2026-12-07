import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../domain/entities/notification_entity.dart';
import '../controllers/notifications_controller.dart';

class NotificationsView extends GetView<NotificationsController> {
  const NotificationsView({super.key});

  IconData _iconForType(NotificationEntity item) {
    final raw = item.rawType?.toUpperCase() ?? '';
    if (raw == 'PAYMENT_CHANGE_APPROVED') {
      return Icons.lock_open_rounded;
    }
    if (raw == 'PAYMENT_CHANGE_REJECTED') {
      return Icons.report_gmailerrorred_rounded;
    }
    if (raw == 'PAYMENT_DETAILS_UPDATED') {
      return Icons.lock_outline_rounded;
    }
    switch (item.type) {
      case NotificationType.payment:
        return Icons.account_balance_wallet_outlined;
      case NotificationType.earnings:
        return Icons.payments_outlined;
      case NotificationType.order:
        return Icons.delivery_dining_outlined;
      case NotificationType.safety:
        return Icons.shield_outlined;
      case NotificationType.system:
        return Icons.notifications_outlined;
    }
  }

  Color _colorForType(NotificationEntity item) {
    final raw = item.rawType?.toUpperCase() ?? '';
    if (raw == 'PAYMENT_CHANGE_APPROVED' || raw == 'PAYMENT_DETAILS_UPDATED') {
      return AppColors.successDark;
    }
    if (raw == 'PAYMENT_CHANGE_REJECTED') {
      return AppColors.errorDark;
    }
    switch (item.type) {
      case NotificationType.payment:
      case NotificationType.earnings:
        return AppColors.primary;
      case NotificationType.order:
        return AppColors.secondary;
      case NotificationType.safety:
        return AppColors.errorDark;
      case NotificationType.system:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          Obx(() {
            final hasUnread = controller.unreadCount.value > 0 ||
                controller.notifications.any((n) => !n.isRead);
            return IconButton(
              icon: const Icon(Icons.done_all_rounded),
              tooltip: 'Mark All as Read',
              onPressed: hasUnread ? () => controller.markAllAsRead() : null,
            );
          }),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.notifications.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value != null &&
            controller.notifications.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.notifications_off_outlined,
                    size: 48,
                    color: AppColors.textTertiaryLight,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    controller.errorMessage.value!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium(),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => controller.loadNotifications(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (controller.notifications.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => controller.loadNotifications(showLoading: false),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.65,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.notifications_none_rounded,
                          size: 52,
                          color: AppColors.textTertiaryLight,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No new notifications',
                          style: AppTextStyles.bodyMedium(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.loadNotifications(showLoading: false),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: controller.notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = controller.notifications[index];
              final iconColor = _colorForType(item);

              return CustomCard(
                onTap: () => controller.onNotificationTap(item),
                backgroundColor: item.isRead
                    ? Theme.of(context).cardColor
                    : AppColors.primaryContainer.withAlpha(40),
                border: Border.all(
                  color: item.isRead
                      ? AppColors.lightCardBorder
                      : AppColors.primary.withAlpha(80),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: iconColor.withAlpha(26),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(_iconForType(item), color: iconColor, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: AppTextStyles.titleMedium().copyWith(
                                    fontWeight: item.isRead
                                        ? FontWeight.w600
                                        : FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (!item.isRead)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(left: 6),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(item.message, style: AppTextStyles.bodyMedium()),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                Formatters.formatTime(item.timestamp),
                                style: AppTextStyles.bodySmall(),
                              ),
                              if (item.isPaymentLockNotification)
                                const Text(
                                  'Open Payout Settings →',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
