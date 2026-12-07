import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../domain/entities/payment_lock_entity.dart';
import '../../../../domain/entities/payout_info_entity.dart';
import '../controllers/profile_controller.dart';
import '../widgets/payment_change_request_sheet.dart';

class PayoutInfoView extends StatefulWidget {
  const PayoutInfoView({super.key});

  @override
  State<PayoutInfoView> createState() => _PayoutInfoViewState();
}

class _PayoutInfoViewState extends State<PayoutInfoView> {
  final ProfileController controller = Get.find<ProfileController>();

  late PaymentOption currentOption;
  final bankNameCtrl = TextEditingController();
  final branchNameCtrl = TextEditingController();
  final holderNameCtrl = TextEditingController();
  final accountNumCtrl = TextEditingController();
  final bbanCtrl = TextEditingController();
  final bankAddressCtrl = TextEditingController();

  final mobileNumCtrl = TextEditingController();
  final agentNumCtrl = TextEditingController();

  StreamSubscription? _payoutSubscription;
  StreamSubscription? _riderSubscription;
  StreamSubscription? _lockSubscription;
  Timer? _unlockCountdownTimer;
  Duration? _remainingUnlockTime;
  bool _hasTriggeredExpiryRefresh = false;

  @override
  void initState() {
    super.initState();
    _populateFields(controller.payoutInfo.value);
    _syncUnlockTimer(controller.paymentLock.value);

    _payoutSubscription = controller.payoutInfo.listen((info) {
      if (mounted) {
        _populateFields(info);
      }
    });

    _riderSubscription = controller.riderProfile.listen((_) {
      if (mounted && holderNameCtrl.text.isEmpty) {
        _populateFields(controller.payoutInfo.value);
      }
    });

    _lockSubscription = controller.paymentLock.listen((lock) {
      if (mounted) {
        _syncUnlockTimer(lock);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.loadPaymentChangeRequest();
      }
    });
  }

  void _syncUnlockTimer(PaymentLockEntity? lock) {
    _unlockCountdownTimer?.cancel();
    _unlockCountdownTimer = null;

    if (lock?.lockStatus == PaymentLockStatus.unlocked &&
        lock?.unlockExpiresAt != null) {
      _hasTriggeredExpiryRefresh = false;
      _updateRemainingUnlockTime(lock!.unlockExpiresAt!);
      _unlockCountdownTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          if (!mounted) return;
          final expiresAt = controller.paymentLock.value?.unlockExpiresAt;
          if (expiresAt == null) return;
          _updateRemainingUnlockTime(expiresAt);
        },
      );
    } else {
      if (mounted) {
        setState(() {
          _remainingUnlockTime = null;
        });
      }
    }
  }

  void _updateRemainingUnlockTime(DateTime expiresAt) {
    final diff = expiresAt.toUtc().difference(DateTime.now().toUtc());
    if (diff.isNegative || diff.inSeconds <= 0) {
      setState(() {
        _remainingUnlockTime = Duration.zero;
      });
      _unlockCountdownTimer?.cancel();
      if (!_hasTriggeredExpiryRefresh) {
        _hasTriggeredExpiryRefresh = true;
        controller.loadPaymentChangeRequest();
      }
    } else {
      setState(() {
        _remainingUnlockTime = diff;
      });
    }
  }

  void _populateFields(PayoutInfoEntity? info) {
    final rider = controller.riderProfile.value;
    final riderName = rider?.name ?? '';
    final riderPhone = rider?.phone ?? '';

    setState(() {
      currentOption = info?.paymentOption ?? PaymentOption.bank;

      bankNameCtrl.text = info?.bankName ?? 'Sierra Leone Commercial Bank';
      branchNameCtrl.text = info?.branchName ?? '';
      holderNameCtrl.text = (info?.accountHolderName?.isNotEmpty == true)
          ? info!.accountHolderName!
          : (riderName.isNotEmpty ? riderName : 'Ibrahim Koroma');
      accountNumCtrl.text = info?.accountNumber ?? '•••• 8829';
      bbanCtrl.text = info?.bbanNumber ?? '';
      bankAddressCtrl.text = info?.bankAddress ?? '';

      mobileNumCtrl.text = (info?.mobileNumber?.isNotEmpty == true)
          ? info!.mobileNumber!
          : (riderPhone.isNotEmpty ? riderPhone : '76123456');
      agentNumCtrl.text = info?.agentNumber ?? '';
    });
  }

  @override
  void dispose() {
    _unlockCountdownTimer?.cancel();
    _payoutSubscription?.cancel();
    _riderSubscription?.cancel();
    _lockSubscription?.cancel();
    bankNameCtrl.dispose();
    branchNameCtrl.dispose();
    holderNameCtrl.dispose();
    accountNumCtrl.dispose();
    bbanCtrl.dispose();
    bankAddressCtrl.dispose();
    mobileNumCtrl.dispose();
    agentNumCtrl.dispose();
    super.dispose();
  }

  void _onSave() {
    if (currentOption == PaymentOption.bank) {
      final bank = bankNameCtrl.text.trim();
      final accNum = accountNumCtrl.text.trim();
      final holder = holderNameCtrl.text.trim();

      if (bank.isEmpty) {
        Get.snackbar('Validation', 'Please enter your bank name',
            snackPosition: SnackPosition.BOTTOM);
        return;
      }
      if (accNum.isEmpty) {
        Get.snackbar('Validation', 'Please enter your bank account number',
            snackPosition: SnackPosition.BOTTOM);
        return;
      }
      if (holder.isEmpty) {
        Get.snackbar('Validation', 'Please enter the bank account holder name',
            snackPosition: SnackPosition.BOTTOM);
        return;
      }

      final info = PayoutInfoEntity(
        paymentOption: PaymentOption.bank,
        preferredPayoutMethod: 'Bank Transfer',
        bankName: bank,
        branchName: branchNameCtrl.text.trim().isNotEmpty ? branchNameCtrl.text.trim() : null,
        accountHolderName: holder,
        accountNumber: accNum,
        bbanNumber: bbanCtrl.text.trim().isNotEmpty ? bbanCtrl.text.trim() : null,
        bankAddress: bankAddressCtrl.text.trim().isNotEmpty ? bankAddressCtrl.text.trim() : null,
      );
      controller.savePayoutInfo(info);
    } else {
      final phone = mobileNumCtrl.text.trim();
      if (phone.isEmpty) {
        Get.snackbar('Validation', 'Please enter your Mobile Money phone number',
            snackPosition: SnackPosition.BOTTOM);
        return;
      }

      final opt = currentOption.apiValue;
      final info = PayoutInfoEntity(
        paymentOption: currentOption,
        preferredPayoutMethod: 'Mobile Wallet',
        mobileMoneyOption: opt,
        mobileNumber: phone,
        agentNumber: agentNumCtrl.text.trim().isNotEmpty ? agentNumCtrl.text.trim() : null,
      );
      controller.savePayoutInfo(info);
    }
  }

  void _openChangeRequestSheet(PaymentLockEntity lock) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaymentChangeRequestBottomSheet(
        officialSupportEmail: lock.officialSupportEmail,
        initialEmail: controller.partnerEmail,
      ),
    );
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    return DateFormat('MMM d, yyyy • h:mm a').format(dt.toLocal());
  }

  String _formatRemainingDuration(Duration d) {
    if (d.inSeconds <= 0) return 'Expired';
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    return '${hours}h ${minutes.toString().padLeft(2, '0')}m ${seconds.toString().padLeft(2, '0')}s';
  }

  Widget _buildOptionTab({
    required String title,
    required bool isSelected,
    required bool isDisabled,
    required VoidCallback onTap,
  }) {
    final selectedColor = isDisabled
        ? AppColors.primary.withAlpha(150)
        : AppColors.primary;
    final unselectedTextColor = isDisabled
        ? AppColors.textTertiaryLight
        : AppColors.textPrimaryLight;

    return Expanded(
      child: GestureDetector(
        onTap: isDisabled ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? selectedColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : unselectedTextColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentLockBanners(PaymentLockEntity? lock) {
    if (lock == null || lock.lockStatus == PaymentLockStatus.editable) {
      return const SizedBox.shrink();
    }

    switch (lock.lockStatus) {
      case PaymentLockStatus.editable:
        return const SizedBox.shrink();

      case PaymentLockStatus.locked:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withAlpha(65),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withAlpha(80)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_outline_rounded, color: AppColors.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Payment Details Locked for Security',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Once your partner account is approved, payout details are locked. Submit an official change request below or contact ${lock.officialSupportEmail} for assistance.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (lock.lastRejectedRequest != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.error.withAlpha(110)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.errorDark, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Last Change Request Declined',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.errorDark,
                            ),
                          ),
                          if (lock.lastRejectedRequest!.adminNote != null &&
                              lock.lastRejectedRequest!.adminNote!.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Admin Note: ${lock.lastRejectedRequest!.adminNote!.trim()}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.errorDark,
                              ),
                            ),
                          ],
                          if (lock.lastRejectedRequest!.reviewedAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Reviewed: ${_formatDate(lock.lastRejectedRequest!.reviewedAt)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.errorDark.withAlpha(200),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
        );

      case PaymentLockStatus.pendingRequest:
        final pending = lock.pendingRequest;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.warning.withAlpha(140)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.hourglass_top_rounded, color: AppColors.warningDark, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pending Admin Confirmation',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warningDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Your payment details remain locked until an Admin reviews and unlocks your account.',
                          style: TextStyle(fontSize: 12, color: AppColors.warningDark),
                        ),
                        if (pending != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Reason: ${pending.reason}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.warningDark,
                            ),
                          ),
                          if (pending.createdAt != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Submitted: ${_formatDate(pending.createdAt)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.warningDark.withAlpha(200),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        );

      case PaymentLockStatus.unlocked:
        final expiresAt = lock.unlockExpiresAt;
        final remainingStr = _remainingUnlockTime != null
            ? _formatRemainingDuration(_remainingUnlockTime!)
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.success.withAlpha(130)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_open_rounded, color: AppColors.successDark, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Temporarily Unlocked for One-Time Update',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.successDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Unlocked for one-time update. Saving your changes will automatically lock your payment details again.',
                          style: TextStyle(fontSize: 12, color: AppColors.successDark),
                        ),
                        if (expiresAt != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.timer_outlined, size: 14, color: AppColors.successDark),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  remainingStr != null
                                      ? 'Time remaining: $remainingStr (Expires ${_formatDate(expiresAt)})'
                                      : 'Expires: ${_formatDate(expiresAt)}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.successDark,
                                  ),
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
            ),
            const SizedBox(height: 20),
          ],
        );
    }
  }

  BadgeType _statusBadgeType(PaymentChangeRequestStatus status) {
    switch (status) {
      case PaymentChangeRequestStatus.approved:
      case PaymentChangeRequestStatus.completed:
        return BadgeType.success;
      case PaymentChangeRequestStatus.rejected:
      case PaymentChangeRequestStatus.expired:
        return BadgeType.error;
      case PaymentChangeRequestStatus.pending:
        return BadgeType.warning;
    }
  }

  Widget _buildRecentRequestsSection(List<PaymentChangeRequestEntity> requests) {
    if (requests.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        Text('Recent Change Requests', style: AppTextStyles.titleMedium()),
        const SizedBox(height: 10),
        ...requests.map(
          (req) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: CustomCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      StatusBadge(
                        text: req.status.apiValue,
                        type: _statusBadgeType(req.status),
                      ),
                      if (req.createdAt != null)
                        Text(
                          _formatDate(req.createdAt),
                          style: AppTextStyles.bodySmall(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(req.reason, style: AppTextStyles.bodyMedium()),
                  if (req.adminNote != null && req.adminNote!.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Admin Note: ${req.adminNote!.trim()}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: req.status == PaymentChangeRequestStatus.rejected
                            ? AppColors.errorDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActionBar(PaymentLockEntity? lock) {
    final lockStatus = lock?.lockStatus ?? PaymentLockStatus.editable;

    if (lockStatus == PaymentLockStatus.locked && lock != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: Border(top: BorderSide(color: AppColors.lightCardBorder)),
        ),
        child: CustomButton(
          text: 'Request Payment Change',
          icon: Icons.lock_reset_rounded,
          onPressed: () => _openChangeRequestSheet(lock),
        ),
      );
    }

    if (lockStatus == PaymentLockStatus.pendingRequest) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: Border(top: BorderSide(color: AppColors.lightCardBorder)),
        ),
        child: const CustomButton(
          text: 'Pending Admin Confirmation',
          icon: Icons.hourglass_empty_rounded,
          onPressed: null,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(top: BorderSide(color: AppColors.lightCardBorder)),
      ),
      child: Obx(
        () => CustomButton(
          text: 'Save Payout Details',
          icon: Icons.check,
          isLoading: controller.isLoading.value,
          onPressed: controller.isLoading.value ? null : _onSave,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.payoutInfo),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reload Payout Details',
            onPressed: () => controller.loadPayoutInfo(showLoading: true),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final lock = controller.paymentLock.value;
          final isLocked = lock?.isLocked ?? false;
          final recentRequests = controller.recentPaymentChangeRequests.toList();

          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => controller.loadPayoutInfo(showLoading: false),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Payout & Direct Deposit', style: AppTextStyles.headlineSmall()),
                        const SizedBox(height: 4),
                        Text(
                          'Choose how you want to receive your weekly earnings and instant cashouts.',
                          style: AppTextStyles.bodyMedium(),
                        ),
                        const SizedBox(height: 16),

                        _buildPaymentLockBanners(lock),

                        // 3-Option Method Selector Toggle
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.lightCardBorder),
                          ),
                          child: Row(
                            children: [
                              _buildOptionTab(
                                title: AppStrings.bank,
                                isSelected: currentOption == PaymentOption.bank,
                                isDisabled: isLocked,
                                onTap: () => setState(() => currentOption = PaymentOption.bank),
                              ),
                              _buildOptionTab(
                                title: AppStrings.orangeMoney,
                                isSelected: currentOption == PaymentOption.orangeMoney,
                                isDisabled: isLocked,
                                onTap: () => setState(() => currentOption = PaymentOption.orangeMoney),
                              ),
                              _buildOptionTab(
                                title: AppStrings.afriMoney,
                                isSelected: currentOption == PaymentOption.afriMoney,
                                isDisabled: isLocked,
                                onTap: () => setState(() => currentOption = PaymentOption.afriMoney),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Form Fields
                        if (currentOption == PaymentOption.bank) ...[
                          CustomTextField(
                            controller: bankNameCtrl,
                            label: '${AppStrings.bankName} *',
                            hintText: 'Sierra Leone Commercial Bank',
                            prefixIcon: Icons.account_balance_outlined,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: branchNameCtrl,
                            label: AppStrings.branchName,
                            hintText: 'Head Office / Siaka Stevens',
                            prefixIcon: Icons.location_city_outlined,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: holderNameCtrl,
                            label: '${AppStrings.accountHolder} *',
                            hintText: 'Ibrahim Koroma',
                            prefixIcon: Icons.person_outline,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: accountNumCtrl,
                            label: '${AppStrings.accountNumber} *',
                            hintText: '•••• 8829',
                            keyboardType: TextInputType.number,
                            prefixIcon: Icons.numbers_outlined,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: bbanCtrl,
                            label: '${AppStrings.bbanNumber} (Optional)',
                            hintText: 'SL0010001000123456789',
                            prefixIcon: Icons.tag,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: bankAddressCtrl,
                            label: '${AppStrings.bankAddress} (Optional)',
                            hintText: '15 Siaka Stevens St, Freetown',
                            prefixIcon: Icons.place_outlined,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                        ] else if (currentOption == PaymentOption.orangeMoney) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF7ED),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFFED7AA)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline, size: 18, color: Color(0xFFC2410C)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    AppStrings.mobileWalletOrangeNotice,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFC2410C),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: mobileNumCtrl,
                            label: '${AppStrings.mobileNumber} *',
                            hintText: '+232 76 123456',
                            keyboardType: TextInputType.phone,
                            prefixIcon: Icons.phone_android_outlined,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: agentNumCtrl,
                            label: AppStrings.agentNumber,
                            hintText: 'AG-9081',
                            prefixIcon: Icons.badge_outlined,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFBBF7D0)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline, size: 18, color: Color(0xFF15803D)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    AppStrings.mobileWalletAfriNotice,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: mobileNumCtrl,
                            label: '${AppStrings.mobileNumber} *',
                            hintText: '+232 77 123456',
                            keyboardType: TextInputType.phone,
                            prefixIcon: Icons.phone_android_outlined,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: agentNumCtrl,
                            label: AppStrings.agentNumber,
                            hintText: 'AG-9081',
                            prefixIcon: Icons.badge_outlined,
                            readOnly: isLocked,
                            enabled: !isLocked,
                          ),
                        ],

                        _buildRecentRequestsSection(recentRequests),
                      ],
                    ),
                  ),
                ),
              ),

              _buildBottomActionBar(lock),
            ],
          );
        }),
      ),
    );
  }
}
