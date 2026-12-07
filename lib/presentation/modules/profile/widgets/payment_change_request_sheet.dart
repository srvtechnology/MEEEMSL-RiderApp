import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../controllers/profile_controller.dart';

class PaymentChangeRequestBottomSheet extends StatefulWidget {
  final String officialSupportEmail;
  final String initialEmail;

  const PaymentChangeRequestBottomSheet({
    super.key,
    required this.officialSupportEmail,
    this.initialEmail = '',
  });

  @override
  State<PaymentChangeRequestBottomSheet> createState() =>
      _PaymentChangeRequestBottomSheetState();
}

class _PaymentChangeRequestBottomSheetState
    extends State<PaymentChangeRequestBottomSheet> {
  final ProfileController _controller = Get.find<ProfileController>();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _reasonCtrl;
  late final TextEditingController _emailCtrl;

  @override
  void initState() {
    super.initState();
    _reasonCtrl = TextEditingController();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await _controller.submitPaymentChangeRequest(
      reason: _reasonCtrl.text.trim(),
      requesterEmail: _emailCtrl.text.trim(),
    );
    if (success && mounted) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Get.back();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor =
        isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: borderColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Request Payment Change',
                          style: AppTextStyles.headlineSmall(),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Explain why you need to update your bank or mobile money payout details. Once approved by Admin, your account will unlock for a one-time update.',
                    style: AppTextStyles.bodySmall(),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer.withAlpha(60),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary.withAlpha(60)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.support_agent_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Official Support: ${widget.officialSupportEmail}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _reasonCtrl,
                    label: 'Reason for Change *',
                    hintText:
                        'e.g. Lost old Orange Money SIM, switching to new registered number',
                    maxLines: 3,
                    prefixIcon: Icons.edit_note_rounded,
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.length < 5) {
                        return 'Please enter at least 5 characters explaining the change.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _emailCtrl,
                    label: 'Contact Email (Optional)',
                    hintText: 'partner@example.com',
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isNotEmpty &&
                          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(trimmed)) {
                        return 'Please enter a valid contact email address.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  Obx(
                    () => CustomButton(
                      text: 'Submit Official Request',
                      icon: Icons.send_rounded,
                      isLoading:
                          _controller.isSubmittingPaymentChangeRequest.value,
                      onPressed:
                          _controller.isSubmittingPaymentChangeRequest.value
                              ? null
                              : _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
