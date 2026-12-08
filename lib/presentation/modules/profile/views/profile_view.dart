import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../domain/entities/payment_lock_entity.dart';
import '../controllers/profile_controller.dart';
import '../../main_layout/controllers/main_layout_controller.dart';
import '../../../routes/app_routes.dart';
import 'documents_view.dart';
import 'operating_zones_view.dart';
import 'payout_info_view.dart';
import 'vehicle_info_view.dart';
import 'rider_settings_view.dart';
import 'delete_account_webview.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.profile),
      ),
      body: RefreshIndicator(
        onRefresh: () => controller.loadAllProfileData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Rider Avatar, Total Deliveries & Approval Status Card
              _buildRiderHeader(context),
              const SizedBox(height: 16),

              // Profile & Preferences Settings Sections
              CustomCard(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.badge_outlined, color: AppColors.primary),
                      title: const Text('Documents & Verification'),
                      subtitle: const Text('ID, Driver License, Insurance', style: TextStyle(fontSize: 12)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => Get.to(() => const DocumentsView()),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.two_wheeler_outlined, color: AppColors.primary),
                      title: const Text(AppStrings.vehicleDetails),
                      subtitle: const Text('2/3/4-Wheeler & Plate', style: TextStyle(fontSize: 12)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => Get.to(() => const VehicleInfoView()),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.map_outlined, color: AppColors.primary),
                      title: const Text(AppStrings.operatingZones),
                      subtitle: const Text('Select preferred districts', style: TextStyle(fontSize: 12)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => Get.to(() => const OperatingZonesView()),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.primary),
                      title: const Text(AppStrings.payoutInfo),
                      subtitle: Obx(() {
                        final lock = controller.paymentLock.value;
                        if (lock == null || lock.lockStatus == PaymentLockStatus.editable) {
                          return const Text('Bank account & Mobile Money', style: TextStyle(fontSize: 12));
                        }
                        switch (lock.lockStatus) {
                          case PaymentLockStatus.locked:
                            return const Text('Locked • Submit change request to edit', style: TextStyle(fontSize: 12));
                          case PaymentLockStatus.pendingRequest:
                            return const Text('Pending Admin confirmation', style: TextStyle(fontSize: 12, color: AppColors.warningDark));
                          case PaymentLockStatus.unlocked:
                            return const Text('Unlocked for one-time update', style: TextStyle(fontSize: 12, color: AppColors.successDark));
                          case PaymentLockStatus.editable:
                            return const Text('Bank account & Mobile Money', style: TextStyle(fontSize: 12));
                        }
                      }),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => Get.to(() => const PayoutInfoView()),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined, color: AppColors.primary),
                      title: const Text('Settings & Preferences'),
                      subtitle: const Text('Notifications, navigation, units & password', style: TextStyle(fontSize: 12)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => Get.to(() => const RiderSettingsView()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Terms & Privacy
              CustomCard(
                child: ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
                  title: const Text(AppStrings.termsPrivacy),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () => Get.toNamed(AppRoutes.termsPrivacy),
                ),
              ),
              const SizedBox(height: 12),

              // Delete Account
              CustomCard(
                child: ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  title: const Text(
                    AppStrings.deleteAccount,
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Request permanent account and data deletion',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () => Get.toNamed(AppRoutes.deleteAccount),
                ),
              ),
              const SizedBox(height: 20),

              // Logout Button
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                tileColor: AppColors.errorLight,
                leading: const Icon(Icons.logout_rounded, color: AppColors.errorDark),
                title: const Text(
                  AppStrings.logout,
                  style: TextStyle(color: AppColors.errorDark, fontWeight: FontWeight.w700),
                ),
                onTap: () => controller.logout(),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  String _getInitials(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return 'R';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Widget _buildRiderHeader(BuildContext context) {
    return Obx(() {
      final rider = controller.riderProfile.value;
      final user = controller.riderSettings.value.user;

      final name = (rider?.name != null && rider!.name.trim().isNotEmpty)
          ? rider.name.trim()
          : (user?.name != null && user!.name.trim().isNotEmpty)
              ? user.name.trim()
              : 'Ibrahim Koroma';

      final email = (rider?.email != null && rider!.email.trim().isNotEmpty)
          ? rider.email.trim()
          : (user?.email != null && user!.email.trim().isNotEmpty)
              ? user.email.trim()
              : 'rider.ibrahim@example.com';

      final phone = (rider?.phone != null && rider!.phone.trim().isNotEmpty)
          ? rider.phone.trim()
          : (user?.phone != null && user!.phone.trim().isNotEmpty)
              ? ((user.phoneCountryCode.isNotEmpty && !user.phone.startsWith('+'))
                  ? '${user.phoneCountryCode} ${user.phone}'
                  : user.phone)
              : '+232 76 123456';

      final avatarUrl = (rider?.avatar != null && rider!.avatar.trim().isNotEmpty)
          ? rider.avatar.trim()
          : (user?.image != null && user!.image!.trim().isNotEmpty)
              ? user.image!.trim()
              : '';

      final status = (rider?.status ?? rider?.approvalStatus ?? 'APPROVED').toUpperCase();
      final isSuspended = rider?.isSuspended ?? (status == 'SUSPENDED');
      final isApproved = !isSuspended && (rider?.isApproved ?? (status == 'APPROVED'));

      final BadgeType badgeType;
      final String badgeText;
      if (isSuspended) {
        badgeType = BadgeType.error;
        badgeText = 'SUSPENDED';
      } else if (isApproved) {
        badgeType = BadgeType.success;
        badgeText = 'APPROVED';
      } else {
        badgeType = BadgeType.warning;
        badgeText = 'IN REVIEW';
      }

      final totalTrips = (rider?.totalTrips != null && rider!.totalTrips > 0)
          ? rider.totalTrips
          : (controller.totalDeliveries.value > 0
              ? controller.totalDeliveries.value
              : (controller.riderSettings.value.stats?.completedDeliveriesCount ?? 0));

      final balanceVal = (rider?.walletBalance != null && rider!.walletBalance > 0)
          ? rider.walletBalance
          : (controller.walletBalance.value > 0
              ? controller.walletBalance.value
              : (controller.riderSettings.value.stats?.totalEarnings ?? 0.0));

      return CustomCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.primaryContainer,
                  backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl.isEmpty
                      ? Text(
                          _getInitials(name),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              style: AppTextStyles.headlineSmall(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          StatusBadge(
                            text: badgeText,
                            type: badgeType,
                          ),
                        ],
                      ),
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(email, style: AppTextStyles.bodySmall()),
                        Row(
                          children: [
                            Expanded(child: Text(phone, style: AppTextStyles.bodySmall())),
                            TextButton.icon(
                              onPressed: () => _showEditProfileBottomSheet(context, rider, name, phone, email),
                              icon: const Icon(Icons.edit, size: 14),
                              label: const Text('Edit', style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Expanded(child: Text(phone, style: AppTextStyles.bodySmall())),
                            TextButton.icon(
                              onPressed: () => _showEditProfileBottomSheet(context, rider, name, phone, email),
                              icon: const Icon(Icons.edit, size: 14),
                              label: const Text('Edit', style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      if (Get.isRegistered<MainLayoutController>()) {
                        Get.find<MainLayoutController>().changeTab(1);
                      } else {
                        Get.toNamed(AppRoutes.orderHistory);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          Text(
                            '$totalTrips',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                          const SizedBox(height: 2),
                          Text(AppStrings.totalDeliveries, style: AppTextStyles.labelSmall()),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(height: 24, width: 1, color: AppColors.lightCardBorder),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      if (Get.isRegistered<MainLayoutController>()) {
                        Get.find<MainLayoutController>().changeTab(2);
                      } else {
                        Get.toNamed(AppRoutes.earnings);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          Text(
                            'Nle ${balanceVal.toStringAsFixed(1)}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.successDark),
                          ),
                          const SizedBox(height: 2),
                          Text('Balance', style: AppTextStyles.labelSmall()),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  void _showEditProfileBottomSheet(
    BuildContext context,
    dynamic rider,
    String initialName,
    String initialPhone, [
    String initialEmail = '',
  ]) {
    String selectedCountryCode = Formatters.inferCountryCode(
      initialPhone,
      fallback: rider?.phoneCountryCode?.toString() ?? '+232',
    );
    final initialNationalPhone = initialPhone.trim().isNotEmpty
        ? Formatters.extractNationalDigits(initialPhone, countryCode: selectedCountryCode)
        : '';

    final nameController = TextEditingController(text: initialName);
    final phoneController = TextEditingController(
      text: initialNationalPhone.isNotEmpty ? initialNationalPhone : initialPhone,
    );
    final emailController = TextEditingController(text: initialEmail);
    final vehicleNameController = TextEditingController(
        text: rider?.vehicleName ?? rider?.vehicle?.model ?? '');
    final vehicleNumberController = TextEditingController(
        text: rider?.vehicleNumber ?? rider?.vehicle?.licensePlate ?? '');

    String selectedVehicleType = rider?.vehicleType ?? '2_WHEELER';
    if (!['2_WHEELER', '3_WHEELER', '4_WHEELER', 'BICYCLE'].contains(selectedVehicleType)) {
      selectedVehicleType = '2_WHEELER';
    }

    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, setSheetState) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Edit Rider Profile', style: AppTextStyles.headlineSmall()),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Get.back(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: nameController,
                    label: 'Full Name',
                    prefixIcon: Icons.person_outline,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Phone Number',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).inputDecorationTheme.fillColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.lightCardBorder,
                            width: 1,
                          ),
                        ),
                        child: Center(
                          child: DropdownButton<String>(
                            value: selectedCountryCode,
                            underline: const SizedBox(),
                            icon: const Icon(Icons.arrow_drop_down, size: 20),
                            items: const [
                              DropdownMenuItem(value: '+232', child: Text('🇸🇱 +232')),
                              DropdownMenuItem(value: '+91', child: Text('🇮🇳 +91')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setSheetState(() => selectedCountryCode = val);
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CustomTextField(
                          controller: phoneController,
                          hintText: '076886661 or 8420863609',
                          keyboardType: TextInputType.phone,
                          prefixIcon: Icons.phone_outlined,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s()]')),
                            LengthLimitingTextInputFormatter(16),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: emailController,
                    label: 'Email Address',
                    hintText: 'e.g. alex.rider@example.com',
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      'Add email to receive weekly earnings summaries and tax invoices',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryLight,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Vehicle Type',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildVehicleTypeChip('2_WHEELER', '2-Wheeler', Icons.two_wheeler, selectedVehicleType, (val) {
                        setSheetState(() => selectedVehicleType = val);
                      }),
                      _buildVehicleTypeChip('3_WHEELER', '3-Wheeler', Icons.electric_rickshaw_rounded, selectedVehicleType, (val) {
                        setSheetState(() => selectedVehicleType = val);
                      }),
                      _buildVehicleTypeChip('4_WHEELER', '4-Wheeler', Icons.directions_car_rounded, selectedVehicleType, (val) {
                        setSheetState(() => selectedVehicleType = val);
                      }),
                      _buildVehicleTypeChip('BICYCLE', 'Bicycle', Icons.pedal_bike_rounded, selectedVehicleType, (val) {
                        setSheetState(() => selectedVehicleType = val);
                      }),
                    ],
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: vehicleNameController,
                    label: 'Vehicle Model / Name',
                    hintText: 'e.g. Honda CB Shine 125',
                    prefixIcon: Icons.minor_crash_outlined,
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: vehicleNumberController,
                    label: 'Vehicle License Plate',
                    hintText: 'e.g. SL-AA-9988',
                    prefixIcon: Icons.badge_outlined,
                  ),
                  const SizedBox(height: 20),
                  Obx(() => CustomButton(
                        text: 'Save Changes',
                        isLoading: controller.isLoading.value,
                        onPressed: () async {
                          final trimmedPhone = phoneController.text.trim();
                          final trimmedEmail = emailController.text.trim();
                          if (trimmedPhone.isEmpty && trimmedEmail.isEmpty) {
                            Get.snackbar(
                              'Validation',
                              'You must keep either an email address or a phone number on your account.',
                              snackPosition: SnackPosition.BOTTOM,
                            );
                            return;
                          }
                          if (trimmedPhone.isNotEmpty) {
                            final phoneErr = Validators.validatePhone(
                              trimmedPhone,
                              countryCode: selectedCountryCode,
                            );
                            if (phoneErr != null) {
                              Get.snackbar(
                                'Validation',
                                phoneErr,
                                snackPosition: SnackPosition.BOTTOM,
                              );
                              return;
                            }
                          }
                          final success = await controller.updateRiderProfile(
                            name: nameController.text.trim(),
                            phone: trimmedPhone,
                            phoneCountryCode: selectedCountryCode,
                            email: trimmedEmail,
                            vehicleType: selectedVehicleType,
                            vehicleName: vehicleNameController.text.trim(),
                            vehicleNumber: vehicleNumberController.text.trim(),
                          );
                          if (success && (Get.isBottomSheetOpen ?? false)) {
                            Get.back();
                          }
                        },
                      )),
                ],
              ),
            ),
          );
        },
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildVehicleTypeChip(
    String code,
    String label,
    IconData icon,
    String selectedCode,
    ValueChanged<String> onSelected,
  ) {
    final isSelected = selectedCode == code;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: isSelected ? Colors.white : AppColors.primary,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? Colors.white : AppColors.textPrimaryLight,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.primaryContainer.withAlpha(50),
      onSelected: (_) => onSelected(code),
    );
  }
}
