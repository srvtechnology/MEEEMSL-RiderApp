import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../data/datasources/auth_local_datasource.dart';
import '../modules/main_layout/controllers/main_layout_controller.dart';
import '../modules/profile/controllers/profile_controller.dart';
import '../routes/app_routes.dart';

class RiderDrawer extends StatelessWidget {
  const RiderDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final localDataSource = Get.isRegistered<AuthLocalDataSource>()
        ? Get.find<AuthLocalDataSource>()
        : null;
    final rider = localDataSource?.getSavedRider();
    final user = localDataSource?.getSavedUser();

    final name = (rider?.name != null && rider!.name.trim().isNotEmpty)
        ? rider.name.trim()
        : (user?.name != null && user!.name.trim().isNotEmpty)
            ? user.name.trim()
            : 'Alex Rider';
    final email = (rider?.email != null && rider!.email.trim().isNotEmpty)
        ? rider.email.trim()
        : (user?.email != null && user!.email.trim().isNotEmpty)
            ? user.email.trim()
            : '';
    final phone = (rider?.phone != null && rider!.phone.trim().isNotEmpty)
        ? rider.phone.trim()
        : (user?.phone != null && user!.phone.trim().isNotEmpty)
            ? ((user.phoneCountryCode.isNotEmpty && !user.phone.startsWith('+'))
                ? '${user.phoneCountryCode} ${user.phone}'
                : user.phone)
            : '';
    final displaySubtitle = email.isNotEmpty ? email : (phone.isNotEmpty ? phone : 'Partner');
    final vehicle = rider?.vehicleType?.replaceAll('_', ' ') ?? '2-Wheeler Partner';

    return Drawer(
      child: Column(
        children: [
          // Rider Header
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              gradient: AppColors.cardHeaderGradient,
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'R',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 24,
                ),
              ),
            ),
            accountName: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            accountEmail: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(displaySubtitle, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(40),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    vehicle,
                    style: const TextStyle(fontSize: 10.5, color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          // Menu List
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildDrawerItem(
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard_rounded,
                  title: 'Dashboard',
                  tabIndex: 0,
                  context: context,
                ),
                _buildDrawerItem(
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long_rounded,
                  title: 'Orders',
                  tabIndex: 1,
                  context: context,
                ),
                // Checklist item 1: "My Revenue" menu option
                _buildDrawerItem(
                  icon: Icons.account_balance_wallet_outlined,
                  activeIcon: Icons.account_balance_wallet_rounded,
                  title: AppStrings.myRevenue,
                  tabIndex: 2,
                  context: context,
                  isHighlighted: true,
                ),
                _buildDrawerItem(
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  title: 'Profile',
                  tabIndex: 3,
                  context: context,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.two_wheeler_outlined, color: AppColors.primary),
                  title: const Text('Vehicle Details', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Get.back();
                    Get.toNamed(AppRoutes.vehicleInfo);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.map_outlined, color: AppColors.primary),
                  title: const Text('Operating Zones', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Get.back();
                    Get.toNamed(AppRoutes.operatingZones);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.badge_outlined, color: AppColors.primary),
                  title: const Text('Documents & Verification', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Get.back();
                    Get.toNamed(AppRoutes.documents);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined, color: AppColors.primary),
                  title: const Text('Payout Information', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Get.back();
                    Get.toNamed(AppRoutes.payoutInfo);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined, color: AppColors.primary),
                  title: const Text('Notifications', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: Get.isRegistered<MainLayoutController>()
                      ? Obx(() {
                          final count = Get.find<MainLayoutController>()
                              .unreadNotificationsCount
                              .value;
                          if (count <= 0) return const SizedBox.shrink();
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              count > 99 ? '99+' : '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        })
                      : null,
                  onTap: () {
                    Get.back();
                    Get.toNamed(AppRoutes.notifications);
                  },
                ),
              ],
            ),
          ),

          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.errorDark),
            title: const Text(
              'Log Out',
              style: TextStyle(color: AppColors.errorDark, fontWeight: FontWeight.w700),
            ),
            onTap: () {
              Get.back();
              if (Get.isRegistered<ProfileController>()) {
                Get.find<ProfileController>().logout();
              } else {
                Get.offAllNamed(AppRoutes.login);
              }
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required IconData activeIcon,
    required String title,
    required int tabIndex,
    required BuildContext context,
    bool isHighlighted = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final hasMainController = Get.isRegistered<MainLayoutController>();
    final isSelected = hasMainController && Get.find<MainLayoutController>().currentIndex.value == tabIndex;

    return ListTile(
      leading: Icon(
        isSelected ? activeIcon : icon,
        color: isSelected || isHighlighted
            ? (isDark ? AppColors.primaryLight : AppColors.primary)
            : textSecondary,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isSelected || isHighlighted ? FontWeight.w700 : FontWeight.w500,
          color: isSelected
              ? (isDark ? AppColors.primaryLight : AppColors.primary)
              : textPrimary,
        ),
      ),
      trailing: isHighlighted
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF064E3B).withAlpha(150)
                    : const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF10B981)),
              ),
              child: Text(
                'Wallet',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
                ),
              ),
            )
          : null,
      selected: isSelected,
      onTap: () {
        Get.back(); // close drawer
        if (hasMainController) {
          Get.find<MainLayoutController>().changeTab(tabIndex);
        } else {
          Get.offAllNamed(AppRoutes.main);
        }
      },
    );
  }
}
