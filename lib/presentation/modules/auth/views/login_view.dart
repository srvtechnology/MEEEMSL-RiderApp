import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../controllers/auth_controller.dart';
import '../../../routes/app_routes.dart';

class LoginView extends GetView<AuthController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              // Brand Logo
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/logo/logo-icon.png',
                      width: 56,
                      height: 56,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.appName,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                        Text(
                          'Delivery Partner App',
                          style: AppTextStyles.labelSmall(color: AppColors.textSecondaryLight),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              Text(
                AppStrings.welcomeBack,
                style: AppTextStyles.headlineLarge(),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.loginSubtitle,
                style: AppTextStyles.bodyMedium(),
              ),
              const SizedBox(height: 20),

              // Pending Approval Banner
              Obx(() {
                if (!controller.isPendingApproval.value) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFB300), width: 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.hourglass_empty_rounded, color: Color(0xFFF57C00), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Account Pending Verification',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFE65100),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              controller.pendingApprovalMessage.value.isNotEmpty
                                  ? controller.pendingApprovalMessage.value
                                  : AppStrings.accountPendingVerification,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF5D4037),
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),

              // Login Mode Toggle Chips (Password vs Phone OTP vs Email OTP)
              Obx(() => Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).inputDecorationTheme.fillColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.lightCardBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              controller.loginTab.value = LoginTabType.password;
                              controller.isEmailLoginMode.value = true;
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: controller.loginTab.value == LoginTabType.password
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Password',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: controller.loginTab.value == LoginTabType.password
                                          ? Colors.white
                                          : AppColors.textPrimaryLight,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              controller.loginTab.value = LoginTabType.phoneOtp;
                              controller.isEmailLoginMode.value = false;
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: controller.loginTab.value == LoginTabType.phoneOtp
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Phone OTP',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: controller.loginTab.value == LoginTabType.phoneOtp
                                          ? Colors.white
                                          : AppColors.textPrimaryLight,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              controller.loginTab.value = LoginTabType.emailOtp;
                              controller.isEmailLoginMode.value = false;
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: controller.loginTab.value == LoginTabType.emailOtp
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Email OTP',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: controller.loginTab.value == LoginTabType.emailOtp
                                          ? Colors.white
                                          : AppColors.textPrimaryLight,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 24),

              // Form fields based on selected login mode
              Obx(() {
                switch (controller.loginTab.value) {
                  case LoginTabType.password:
                    return _buildEmailPasswordForm(context);
                  case LoginTabType.phoneOtp:
                    return _buildPhoneOtpForm(context);
                  case LoginTabType.emailOtp:
                    return _buildEmailOtpForm(context);
                }
              }),

              const SizedBox(height: 28),

              // Register Prompt
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "New delivery partner? ",
                      style: AppTextStyles.bodyMedium(),
                    ),
                    GestureDetector(
                      onTap: () => Get.toNamed(AppRoutes.register),
                      child: Text(
                        "Register Now",
                        style: AppTextStyles.labelLarge(color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 36),
              // Footnote
              Center(
                child: Text.rich(
                  TextSpan(
                    text: 'By continuing, you agree to Meeem ',
                    style: AppTextStyles.bodySmall(),
                    children: [
                      TextSpan(
                        text: 'Terms of Service',
                        style: AppTextStyles.bodySmall(color: AppColors.primary).copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => Get.toNamed(AppRoutes.termsPrivacy, arguments: {'tab': 'terms'}),
                      ),
                      const TextSpan(text: ' & '),
                      TextSpan(
                        text: 'Privacy Policy',
                        style: AppTextStyles.bodySmall(color: AppColors.primary).copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => Get.toNamed(AppRoutes.termsPrivacy, arguments: {'tab': 'privacy'}),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmailPasswordForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextField(
          controller: controller.loginEmailController,
          label: AppStrings.emailOrPhone,
          hintText: 'e.g. rider@example.com or 9876543210',
          keyboardType: TextInputType.emailAddress,
          prefixIcon: Icons.account_circle_outlined,
        ),
        const SizedBox(height: 16),
        Obx(() => CustomTextField(
              controller: controller.loginPasswordController,
              label: AppStrings.password,
              hintText: '••••••••',
              obscureText: !controller.isPasswordVisible.value,
              prefixIcon: Icons.lock_outline,
              suffixIcon: IconButton(
                icon: Icon(
                  controller.isPasswordVisible.value
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => controller.togglePasswordVisibility(),
              ),
            )),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Get.toNamed(AppRoutes.forgotPassword),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: Text(
              AppStrings.forgotPassword,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Obx(() {
          final cooldown = controller.loginCooldownSeconds.value;
          return CustomButton(
            text: cooldown > 0 ? 'Try again in ${cooldown}s' : 'Sign In',
            isLoading: controller.isLoading.value,
            onPressed: cooldown > 0 ? null : () => controller.loginWithEmailPassword(),
          );
        }),
      ],
    );
  }

  Widget _buildPhoneOtpForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).inputDecorationTheme.fillColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.lightCardBorder,
                  width: 1,
                ),
              ),
              child: Center(
                  child: Obx(() {
                        final currentCode =
                            ['+232', '+91'].contains(controller.selectedCountryCode.value)
                                ? controller.selectedCountryCode.value
                                : '+232';
                        return DropdownButton<String>(
                          value: currentCode,
                          underline: const SizedBox(),
                          icon: const Icon(Icons.arrow_drop_down, size: 20),
                          items: const [
                            DropdownMenuItem(value: '+232', child: Text('🇸🇱 +232')),
                            DropdownMenuItem(value: '+91', child: Text('🇮🇳 +91')),
                          ],
                          onChanged: (val) {
                            if (val != null) controller.selectedCountryCode.value = val;
                          },
                        );
                      }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: CustomTextField(
                controller: controller.phoneTextController,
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
        const SizedBox(height: 28),
        Obx(() {
          final cooldown = controller.phoneOtpCooldownSeconds.value;
          return CustomButton(
            text: cooldown > 0 ? 'Resend OTP in ${cooldown}s' : AppStrings.sendOtp,
            isLoading: controller.isLoading.value,
            onPressed: cooldown > 0 ? null : () => controller.sendOtp(),
          );
        }),
      ],
    );
  }

  Widget _buildEmailOtpForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomTextField(
          controller: controller.loginEmailController,
          label: AppStrings.email,
          hintText: 'e.g. rider@example.com',
          keyboardType: TextInputType.emailAddress,
          prefixIcon: Icons.email_outlined,
        ),
        const SizedBox(height: 28),
        Obx(() {
          final cooldown = controller.emailOtpCooldownSeconds.value;
          return CustomButton(
            text: cooldown > 0 ? 'Resend OTP in ${cooldown}s' : 'Send Email OTP',
            isLoading: controller.isLoading.value,
            onPressed: cooldown > 0 ? null : () => controller.sendEmailOtp(),
          );
        }),
      ],
    );
  }
}
