import 'package:dartz/dartz.dart';
import '../../core/error/failures.dart';
import '../entities/rider_entity.dart';
import '../entities/registration_result_entity.dart';
import '../entities/login_response_entity.dart';
import '../entities/phone_otp_result_entity.dart';
import '../entities/email_otp_result_entity.dart';
import '../entities/two_factor_resend_result_entity.dart';

import '../entities/reset_password_result_entity.dart';

abstract class AuthRepository {
  Future<Either<Failure, bool>> login(String phone);
  Future<Either<Failure, RiderEntity>> loginWithPassword(String email, String password);
  Future<Either<Failure, RiderEntity>> verifyOtp(String phone, String otp);

  // Section 3: Rider Login & Session Lifecycle
  Future<Either<Failure, LoginResponseEntity>> loginWithEmailPassword({
    String? email,
    String? identifier,
    String? phone,
    String? phoneCountryCode,
    required String password,
    required String deviceId,
    required String platform,
    required String deviceToken,
    required String userAgent,
  });
  Future<Either<Failure, LoginResponseEntity>> verify2faOtp({
    required String preAuthToken,
    required String otp,
    String? deviceId,
    String? platform,
    String? deviceToken,
    String? userAgent,
  });
  Future<Either<Failure, TwoFactorResendResultEntity>> resend2faOtp({
    required String preAuthToken,
  });
  Future<Either<Failure, SendPhoneOtpResultEntity>> sendPhoneOtp(
    String phone, {
    String? phoneCountryCode,
  });
  Future<Either<Failure, LoginResponseEntity>> verifyPhoneOtp({
    required String phone,
    String? phoneCountryCode,
    required String otp,
    required String deviceId,
    required String platform,
    required String deviceToken,
    required String userAgent,
  });
  Future<Either<Failure, SendEmailOtpResultEntity>> sendEmailOtp(String email);
  Future<Either<Failure, LoginResponseEntity>> verifyEmailOtp({
    required String email,
    required String otp,
    required String deviceId,
    required String platform,
    required String deviceToken,
    required String userAgent,
  });
  Future<Either<Failure, RiderEntity>> register(Map<String, dynamic> riderData);
  Future<Either<Failure, RiderEntity>> submitOnboarding({
    String? name,
    String? phone,
    String? phoneCountryCode,
    String? newPassword,
    String? vehicleType,
    List<String>? vehicleTypes,
    String? vehicleName,
    String? vehicleNumber,
    String? vehicleColor,
    String? vehicleYear,
    String? drivingLicenseNo,
    required List<String> selectedZones,
    required List<String> selectedLocations,
    Map<String, dynamic>? address,
    Map<String, dynamic>? emergencyContact,
    Map<String, dynamic>? payoutInfo,
    String? profileImagePath,
    String? drivingLicenseDocPath,
    String? nationalIdDocPath,
    String? vehicleInsuranceDocPath,
    String? drivingLicenseFrontPath,
    String? drivingLicenseBackPath,
    String? nationalIdPath,
  });
  Future<Either<Failure, RegistrationResultEntity>> selfRegister({
    required String name,
    required String phone,
    String? phoneCountryCode,
    String? email,
    required String password,
    String? vehicleType,
    String? vehicleNumber,
    String? drivingLicense,
    String? deviceId,
    String? platform,
    String? appVersion,
  });
  Future<Either<Failure, VerifyRegistrationResultEntity>> verifyRegistrationOtp({
    String? phone,
    String? phoneCountryCode,
    String? email,
    required String otp,
  });
  Future<Either<Failure, ResendOtpResultEntity>> resendRegistrationOtp({
    String? phone,
    String? phoneCountryCode,
    String? email,
  });
  Future<Either<Failure, SendResetOtpResultEntity>> forgotPassword(String identity, [String? phoneCountryCode]);
  Future<Either<Failure, bool>> resetPassword(String identity, String otp, String newPassword, [String? phoneCountryCode]);
  Future<Either<Failure, RiderEntity?>> getSavedRider();
  Future<Either<Failure, void>> logout();
  Future<Either<Failure, String>> refreshToken();
  Future<Either<Failure, bool>> registerDeviceToken({
    required String token,
    required String deviceId,
    required String platform,
    String? deviceModel,
    String? appVersion,
  });
  Future<Either<Failure, bool>> unregisterDeviceToken({
    required String deviceId,
  });
}

