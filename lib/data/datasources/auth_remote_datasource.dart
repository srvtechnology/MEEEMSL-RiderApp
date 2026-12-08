import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_constants.dart';
import '../../core/error/exceptions.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/rate_limit_parser.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_compressor.dart';
import '../models/rider_model.dart';
import '../models/registration_result_model.dart';
import '../models/login_response_model.dart';
import '../models/phone_otp_result_model.dart';
import '../models/email_otp_result_model.dart';
import '../models/reset_password_result_model.dart';
import '../models/two_factor_resend_result_model.dart';

abstract class AuthRemoteDataSource {
  Future<bool> login(String phone);
  Future<Map<String, dynamic>> loginWithPassword(String email, String password);
  Future<Map<String, dynamic>> verifyOtp(String phone, String otp);
  Future<LoginResponseModel> loginWithEmailPassword({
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
  Future<LoginResponseModel> verify2faOtp({
    required String preAuthToken,
    required String otp,
    String? deviceId,
    String? platform,
    String? deviceToken,
    String? userAgent,
  });
  Future<TwoFactorResendResultModel> resend2faOtp({
    required String preAuthToken,
  });
  Future<SendPhoneOtpResultModel> sendPhoneOtp({
    required String phone,
    String? phoneCountryCode,
  });
  Future<LoginResponseModel> verifyPhoneOtp({
    required String phone,
    String? phoneCountryCode,
    required String otp,
    required String deviceId,
    required String platform,
    required String deviceToken,
    required String userAgent,
  });
  Future<SendEmailOtpResultModel> sendEmailOtp({
    required String email,
  });
  Future<LoginResponseModel> verifyEmailOtp({
    required String email,
    required String otp,
    required String deviceId,
    required String platform,
    required String deviceToken,
    required String userAgent,
  });
  Future<RiderModel> register(Map<String, dynamic> riderData);
  Future<RiderModel> submitOnboarding({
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
  Future<RegistrationResultModel> selfRegister({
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
  Future<VerifyRegistrationResultModel> verifyRegistrationOtp({
    String? phone,
    String? phoneCountryCode,
    String? email,
    required String otp,
  });
  Future<ResendOtpResultModel> resendRegistrationOtp({
    String? phone,
    String? phoneCountryCode,
    String? email,
  });
  Future<SendResetOtpResultModel> forgotPassword(String identity, [String? phoneCountryCode]);
  Future<bool> resetPassword(String identity, String otp, String newPassword, [String? phoneCountryCode]);
  Future<String> refreshToken(String refreshToken);
  Future<void> logout();
  Future<bool> registerDeviceToken({
    required String token,
    required String deviceId,
    required String platform,
    String? deviceModel,
    String? appVersion,
  });
  Future<bool> unregisterDeviceToken({
    required String deviceId,
    String? token,
  });
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final DioClient _dioClient;

  AuthRemoteDataSourceImpl(this._dioClient);

  String _extractErrorMessage(DioException e, String fallback) {
    final body = RateLimitParser.decodeBodyMap(e.response?.data);
    final raw = body?['error'] ?? body?['message'];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    if (e.message != null && e.message!.trim().isNotEmpty) {
      return e.message!.trim();
    }
    return fallback;
  }

  Never _throwCommonOrServerException(DioException e, String msg) {
    if (RateLimitParser.isMobileClientTokenError(e)) {
      throw MobileClientAuthException(message: msg);
    }
    throw ServerException(message: msg, statusCode: e.response?.statusCode);
  }

  @override
  Future<LoginResponseModel> loginWithEmailPassword({
    String? email,
    String? identifier,
    String? phone,
    String? phoneCountryCode,
    required String password,
    required String deviceId,
    required String platform,
    required String deviceToken,
    required String userAgent,
  }) async {
    try {
      final rawIdentifier = (identifier ?? email ?? phone ?? '').trim();
      final isEmail = rawIdentifier.contains('@');
      final effectiveIdentifier = isEmail
          ? rawIdentifier
          : Formatters.sanitizePhoneNumber(rawIdentifier);
      final payload = <String, dynamic>{
        'identifier': effectiveIdentifier,
        if (isEmail) 'email': effectiveIdentifier,
        if (!isEmail && effectiveIdentifier.isNotEmpty) 'phone': effectiveIdentifier,
        if (phoneCountryCode != null && phoneCountryCode.isNotEmpty) 'phoneCountryCode': phoneCountryCode,
        'password': password,
        'deviceId': deviceId,
        'platform': platform,
        'deviceToken': deviceToken,
        'userAgent': userAgent,
      };

      final response = await _dioClient.dio.post(
        ApiEndpoints.login,
        data: payload,
      );
      if (response.statusCode == 200 && response.data != null) {
        final respMap = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);
        return LoginResponseModel.fromJson(respMap);
      }
      throw const ServerException(message: 'Login failed');
    } on DioException catch (e) {
      final respData = e.response?.data is Map ? e.response!.data as Map : {};
      final isSuspended = respData['isSuspended'] as bool? ?? false;
      final isVerified = respData['isVerified'] as bool?;
      final needsApproval = respData['needsApproval'] as bool? ?? false;
      final approvalStatus = respData['approvalStatus']?.toString();
      final msg = respData['error'] ?? respData['message'] ?? 'Login failed';

      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg.toString(),
        );
      }
      if (e.response?.statusCode == 403) {
        if (isSuspended) {
          throw SuspendedException(
            message: msg.toString(),
            authStatus: respData['authStatus']?.toString() ?? 'SUSPENDED',
          );
        }
        if (isVerified == false || msg.toString().toLowerCase().contains('verify')) {
          throw UnverifiedAccountException(
            message: msg.toString(),
            phone: respData['phone']?.toString(),
            email: respData['email']?.toString(),
            verifyUrl: respData['verifyUrl']?.toString(),
          );
        }
        if (needsApproval || approvalStatus == 'PENDING' || msg.toString().toLowerCase().contains('pending')) {
          throw PendingApprovalException(
            message: msg.toString(),
            approvalStatus: approvalStatus ?? 'PENDING',
          );
        }
      }
      _throwCommonOrServerException(e, msg.toString());
    }
  }

  @override
  Future<LoginResponseModel> verify2faOtp({
    required String preAuthToken,
    required String otp,
    String? deviceId,
    String? platform,
    String? deviceToken,
    String? userAgent,
  }) async {
    try {
      final payload = <String, dynamic>{
        'preAuthToken': preAuthToken,
        'otp': otp,
        if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
        if (platform != null && platform.isNotEmpty) 'platform': platform,
        if (deviceToken != null && deviceToken.isNotEmpty) 'deviceToken': deviceToken,
        if (userAgent != null && userAgent.isNotEmpty) 'userAgent': userAgent,
      };

      final response = await _dioClient.dio.post(
        ApiEndpoints.verify2fa,
        data: payload,
      );

      if (response.statusCode == 200 && response.data != null) {
        final respMap = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);
        return LoginResponseModel.fromJson(respMap);
      }
      throw const ServerException(message: '2FA Verification failed');
    } on DioException catch (e) {
      final respData = e.response?.data is Map ? e.response!.data as Map : {};
      final msg = respData['error'] ?? respData['message'] ?? 'Verification failed';
      final isSuspended = respData['isSuspended'] as bool? ?? false;
      final sessionExpired = respData['sessionExpired'] as bool? ?? false;
      final codeExpired = respData['codeExpired'] as bool? ?? false;

      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg.toString(),
          defaultCooldownSeconds: AppConstants.otpLockoutSeconds,
        );
      }
      if (sessionExpired || msg.toString().toLowerCase().contains('session has expired')) {
        throw TwoFactorSessionExpiredException(message: msg.toString());
      }
      if (codeExpired || msg.toString().toLowerCase().contains('code has expired')) {
        throw TwoFactorCodeExpiredException(message: msg.toString());
      }
      if (e.response?.statusCode == 403 || isSuspended) {
        throw SuspendedException(message: msg.toString());
      }
      _throwCommonOrServerException(e, msg.toString());
    }
  }

  @override
  Future<TwoFactorResendResultModel> resend2faOtp({
    required String preAuthToken,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.resend2fa,
        data: {'preAuthToken': preAuthToken},
      );

      if (response.statusCode == 200 && response.data != null) {
        final respMap = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : Map<String, dynamic>.from(response.data as Map);
        return TwoFactorResendResultModel.fromJson(respMap);
      }
      throw const ServerException(message: 'Failed to resend verification code');
    } on DioException catch (e) {
      final respData = e.response?.data is Map ? e.response!.data as Map : {};
      final msg = respData['error'] ?? respData['message'] ?? 'Failed to resend code';
      final sessionExpired = respData['sessionExpired'] as bool? ?? false;
      final cooldownRemaining = respData['cooldownRemaining'] as int?;

      if (sessionExpired || msg.toString().toLowerCase().contains('session has expired')) {
        throw TwoFactorSessionExpiredException(message: msg.toString());
      }
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg.toString(),
        );
      }
      if (cooldownRemaining != null && cooldownRemaining > 0) {
        throw RateLimitException(
          message: msg.toString(),
          cooldownSeconds: cooldownRemaining,
          retryAfter: cooldownRemaining,
          type: RateLimitType.otpCooldown,
        );
      }
      _throwCommonOrServerException(e, msg.toString());
    }
  }

  @override
  Future<SendPhoneOtpResultModel> sendPhoneOtp({
    required String phone,
    String? phoneCountryCode,
  }) async {
    try {
      final cleanPhone = Formatters.sanitizePhoneNumber(phone);
      final payload = <String, dynamic>{
        'phone': cleanPhone.isNotEmpty ? cleanPhone : phone,
        if (phoneCountryCode != null && phoneCountryCode.isNotEmpty)
          'phoneCountryCode': phoneCountryCode,
      };
      final response = await _dioClient.dio.post(
        ApiEndpoints.phoneOtpSend,
        data: payload,
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>;
        return SendPhoneOtpResultModel.fromJson(data);
      }
      throw const ServerException(message: 'Failed to send OTP');
    } on DioException catch (e) {
      final respData = e.response?.data is Map ? e.response!.data as Map : {};
      final isSuspended = respData['isSuspended'] as bool? ?? false;
      final msg = respData['error'] ?? respData['message'] ?? 'Failed to send OTP';

      if (e.response?.statusCode == 403 && isSuspended) {
        throw SuspendedException(
          message: msg.toString(),
          authStatus: respData['authStatus']?.toString() ?? 'SUSPENDED',
        );
      }
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg.toString(),
        );
      }
      _throwCommonOrServerException(e, msg.toString());
    }
  }

  @override
  Future<LoginResponseModel> verifyPhoneOtp({
    required String phone,
    String? phoneCountryCode,
    required String otp,
    required String deviceId,
    required String platform,
    required String deviceToken,
    required String userAgent,
  }) async {
    try {
      final cleanPhone = Formatters.sanitizePhoneNumber(phone);
      final response = await _dioClient.dio.post(
        ApiEndpoints.phoneOtpVerify,
        data: {
          'phone': cleanPhone.isNotEmpty ? cleanPhone : phone,
          if (phoneCountryCode != null && phoneCountryCode.isNotEmpty)
            'phoneCountryCode': phoneCountryCode,
          'otp': otp,
          'deviceId': deviceId,
          'platform': platform,
          'deviceToken': deviceToken,
          'userAgent': userAgent,
        },
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>;
        return LoginResponseModel.fromJson(data);
      }
      throw const ServerException(message: 'Verification failed');
    } on DioException catch (e) {
      final respData = e.response?.data is Map ? e.response!.data as Map : {};
      final msg = respData['error'] ?? respData['message'] ?? 'Invalid OTP code';
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg.toString(),
          defaultCooldownSeconds: AppConstants.otpLockoutSeconds,
        );
      }
      _throwCommonOrServerException(e, msg.toString());
    }
  }

  @override
  Future<SendEmailOtpResultModel> sendEmailOtp({required String email}) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.emailOtpSend,
        data: {'email': email.trim().toLowerCase()},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>? ?? Map<String, dynamic>.from(response.data as Map);
        return SendEmailOtpResultModel.fromJson(data);
      }
      throw const ServerException(message: 'Failed to send OTP to email');
    } on DioException catch (e) {
      final respData = e.response?.data is Map ? e.response!.data as Map : {};
      final isSuspended = respData['isSuspended'] as bool? ?? false;
      final needsVerification = respData['needsVerification'] as bool? ?? false;
      final msg = respData['error'] ?? respData['message'] ?? 'Failed to send OTP to email';

      if (e.response?.statusCode == 403 && needsVerification) {
        throw UnverifiedAccountException(
          message: msg.toString(),
          email: email.trim().toLowerCase(),
          verifyUrl: respData['verifyUrl']?.toString(),
        );
      }
      if (e.response?.statusCode == 403 && isSuspended) {
        throw SuspendedException(
          message: msg.toString(),
          authStatus: respData['authStatus']?.toString() ?? 'SUSPENDED',
        );
      }
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg.toString(),
        );
      }
      _throwCommonOrServerException(e, msg.toString());
    }
  }

  @override
  Future<LoginResponseModel> verifyEmailOtp({
    required String email,
    required String otp,
    required String deviceId,
    required String platform,
    required String deviceToken,
    required String userAgent,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.emailOtpVerify,
        data: {
          'email': email.trim().toLowerCase(),
          'otp': otp.trim(),
          'deviceId': deviceId,
          'platform': platform,
          'deviceToken': deviceToken,
          'userAgent': userAgent,
        },
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>;
        return LoginResponseModel.fromJson(data);
      }
      throw const ServerException(message: 'Verification failed');
    } on DioException catch (e) {
      final respData = e.response?.data is Map ? e.response!.data as Map : {};
      final msg = respData['error'] ?? respData['message'] ?? 'Invalid OTP code';
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg.toString(),
          defaultCooldownSeconds: AppConstants.otpLockoutSeconds,
        );
      }
      _throwCommonOrServerException(e, msg.toString());
    }
  }

  @override
  Future<bool> login(String phone) async {
    try {
      final cleanPhone = Formatters.sanitizePhoneNumber(phone);
      final response = await _dioClient.dio.post(
        ApiEndpoints.login,
        data: {'phone': cleanPhone.isNotEmpty ? cleanPhone : phone},
      );
      return response.statusCode == 200;
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(e);
      }
      throw ServerException(
        message: _extractErrorMessage(e, 'Failed to send verification code'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<Map<String, dynamic>> loginWithPassword(String email, String password) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.loginWithPassword,
        data: {'email': email, 'password': password},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final token = data['token'] as String? ?? 'mock_jwt_token_email';
        final refreshToken = data['refreshToken'] as String? ?? 'mock_refresh_token_email';
        final rider = RiderModel.fromJson(data['rider'] as Map<String, dynamic>);
        return {
          'token': token,
          'refreshToken': refreshToken,
          'rider': rider,
        };
      }
      throw const ServerException(message: 'Invalid email or password');
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(e);
      }
      throw ServerException(
        message: _extractErrorMessage(e, 'Invalid credentials'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<Map<String, dynamic>> verifyOtp(String phone, String otp) async {
    try {
      final cleanPhone = Formatters.sanitizePhoneNumber(phone);
      final response = await _dioClient.dio.post(
        ApiEndpoints.verifyOtp,
        data: {'phone': cleanPhone.isNotEmpty ? cleanPhone : phone, 'otp': otp},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final token = data['token'] as String;
        final refreshToken = data['refreshToken'] as String;
        final rider = RiderModel.fromJson(data['rider'] as Map<String, dynamic>);
        return {
          'token': token,
          'refreshToken': refreshToken,
          'rider': rider,
        };
      }
      throw const ServerException(message: 'Invalid response from server');
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          defaultCooldownSeconds: AppConstants.otpLockoutSeconds,
        );
      }
      throw ServerException(
        message: _extractErrorMessage(e, 'Failed to verify OTP'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<RiderModel> register(Map<String, dynamic> riderData) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.register,
        data: riderData,
      );
      if (response.statusCode == 200 && response.data != null) {
        return RiderModel.fromJson(response.data['rider'] as Map<String, dynamic>);
      }
      throw const ServerException(message: 'Registration failed');
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(e);
      }
      throw ServerException(
        message: _extractErrorMessage(e, 'Registration failed'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<RiderModel> submitOnboarding({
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
  }) async {
    try {
      final effectiveVehicleType = vehicleType ??
          (vehicleTypes != null && vehicleTypes.isNotEmpty
              ? vehicleTypes.first
              : '2_WHEELER');
      final effectiveVehicleTypes = vehicleTypes ?? [effectiveVehicleType];

      final formDataMap = <String, dynamic>{
        'vehicleType': effectiveVehicleType,
        'vehicleTypes': jsonEncode(effectiveVehicleTypes),
        'selectedZones': jsonEncode(selectedZones),
        'selectedLocations': jsonEncode(selectedLocations),
      };

      if (name != null && name.isNotEmpty) formDataMap['name'] = name;
      if (phone != null && phone.isNotEmpty) formDataMap['phone'] = phone;
      if (phoneCountryCode != null && phoneCountryCode.isNotEmpty) {
        formDataMap['phoneCountryCode'] = phoneCountryCode;
      }
      if (newPassword != null && newPassword.isNotEmpty) {
        formDataMap['newPassword'] = newPassword;
      }
      if (vehicleName != null && vehicleName.isNotEmpty) {
        formDataMap['vehicleName'] = vehicleName;
      }
      if (vehicleNumber != null && vehicleNumber.isNotEmpty) {
        formDataMap['vehicleNumber'] = vehicleNumber;
      }
      if (vehicleColor != null && vehicleColor.isNotEmpty) {
        formDataMap['vehicleColor'] = vehicleColor;
      }
      if (vehicleYear != null && vehicleYear.isNotEmpty) {
        formDataMap['vehicleYear'] = vehicleYear;
      }
      if (drivingLicenseNo != null && drivingLicenseNo.isNotEmpty) {
        formDataMap['drivingLicenseNo'] = drivingLicenseNo;
      }

      // Optional legacy/metadata payloads
      if (address != null && address.isNotEmpty) {
        formDataMap['address'] = jsonEncode(address);
      }
      if (emergencyContact != null && emergencyContact.isNotEmpty) {
        formDataMap['emergencyContact'] = jsonEncode(emergencyContact);
      }
      if (payoutInfo != null && payoutInfo.isNotEmpty) {
        // Flat payout fields conforming to API Doc Part 2
        payoutInfo.forEach((key, value) {
          if (value != null) {
            formDataMap[key] = value.toString();
          }
        });
        formDataMap['payoutInfo'] = jsonEncode(payoutInfo);
      }

      // Binary Document files conforming to API Doc Part 1:
      // profileImage, drivingLicenseDoc, nationalIdDoc, vehicleInsuranceDoc
      if (profileImagePath != null &&
          profileImagePath.isNotEmpty &&
          !profileImagePath.startsWith('http')) {
        try {
          final compressedPath = await ImageCompressor.compressImage(
            profileImagePath,
            maxWidth: 800,
            maxHeight: 800,
            quality: 70,
          );
          formDataMap['profileImage'] = await MultipartFile.fromFile(
            compressedPath,
            filename: compressedPath.split('/').last,
          );
        } catch (_) {}
      }

      final effectiveLicenseDoc =
          drivingLicenseDocPath ?? drivingLicenseFrontPath;
      if (effectiveLicenseDoc != null &&
          effectiveLicenseDoc.isNotEmpty &&
          !effectiveLicenseDoc.startsWith('http')) {
        try {
          final compressedPath = await ImageCompressor.compressImage(
            effectiveLicenseDoc,
            maxWidth: 1200,
            maxHeight: 1200,
            quality: 70,
          );
          formDataMap['drivingLicenseDoc'] = await MultipartFile.fromFile(
            compressedPath,
            filename: compressedPath.split('/').last,
          );
        } catch (_) {}
      }

      final effectiveIdDoc = nationalIdDocPath ?? nationalIdPath;
      if (effectiveIdDoc != null &&
          effectiveIdDoc.isNotEmpty &&
          !effectiveIdDoc.startsWith('http')) {
        try {
          final compressedPath = await ImageCompressor.compressImage(
            effectiveIdDoc,
            maxWidth: 1200,
            maxHeight: 1200,
            quality: 70,
          );
          formDataMap['nationalIdDoc'] = await MultipartFile.fromFile(
            compressedPath,
            filename: compressedPath.split('/').last,
          );
        } catch (_) {}
      }

      if (vehicleInsuranceDocPath != null &&
          vehicleInsuranceDocPath.isNotEmpty &&
          !vehicleInsuranceDocPath.startsWith('http')) {
        try {
          final compressedPath = await ImageCompressor.compressImage(
            vehicleInsuranceDocPath,
            maxWidth: 1200,
            maxHeight: 1200,
            quality: 70,
          );
          formDataMap['vehicleInsuranceDoc'] = await MultipartFile.fromFile(
            compressedPath,
            filename: compressedPath.split('/').last,
          );
        } catch (_) {}
      }

      final formData = FormData.fromMap(formDataMap);

      final response = await _dioClient.dio.post(
        ApiEndpoints.onboarding,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>? ??
            response.data as Map<String, dynamic>;
        final riderData = Map<String, dynamic>.from(data['rider'] as Map<String, dynamic>? ?? data);
        if (!riderData.containsKey('onboardingCompleted')) {
          riderData['onboardingCompleted'] = data['onboardingCompleted'] ?? true;
        }
        return RiderModel.fromJson(riderData);
      }
      throw const ServerException(message: 'Onboarding submission failed');
    } on DioException catch (e) {
      if (e.response?.statusCode == 413) {
        throw const ServerException(
          message:
              'Uploaded files are too large. Please select smaller images or documents.',
          statusCode: 413,
        );
      }
      final msg = _extractErrorMessage(e, 'Onboarding submission failed');
      throw ServerException(message: msg, statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<RegistrationResultModel> selfRegister({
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
  }) async {
    try {
      final cleanPhone = Formatters.sanitizePhoneNumber(phone);
      final effectiveCountryCode = (phoneCountryCode != null && phoneCountryCode.isNotEmpty)
          ? phoneCountryCode
          : AppConstants.defaultCountryCode;
      final payload = <String, dynamic>{
        'name': name,
        'phone': cleanPhone.isNotEmpty ? cleanPhone : phone,
        'phoneCountryCode': effectiveCountryCode,
        if (email != null && email.isNotEmpty) 'email': email,
        'password': password,
        'vehicleType': (vehicleType != null && vehicleType.isNotEmpty) ? vehicleType : 'BIKE',
        'vehicleNumber': vehicleNumber ?? '',
        if (drivingLicense != null && drivingLicense.isNotEmpty) 'drivingLicense': drivingLicense,
        if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
        if (platform != null && platform.isNotEmpty) 'platform': platform,
        if (appVersion != null && appVersion.isNotEmpty) 'appVersion': appVersion,
      };

      final telemetryHeaders = <String, String>{
        if (platform != null && platform.isNotEmpty) AppConstants.platformHeader: platform,
        if (appVersion != null && appVersion.isNotEmpty) AppConstants.appVersionHeader: appVersion,
        if (deviceId != null && deviceId.isNotEmpty) AppConstants.deviceIdHeader: deviceId,
      };

      final response = await _dioClient.dio.post(
        ApiEndpoints.register,
        data: payload,
        options: telemetryHeaders.isNotEmpty ? Options(headers: telemetryHeaders) : null,
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>;
        return RegistrationResultModel.fromJson(data);
      }
      throw const ServerException(message: 'Registration failed');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e, 'Registration failed');
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg,
        );
      }
      _throwCommonOrServerException(e, msg);
    }
  }

  @override
  Future<VerifyRegistrationResultModel> verifyRegistrationOtp({
    String? phone,
    String? phoneCountryCode,
    String? email,
    required String otp,
  }) async {
    try {
      final cleanPhone = phone != null ? Formatters.sanitizePhoneNumber(phone) : null;
      final payload = <String, dynamic>{
        'otp': otp,
        if (cleanPhone != null && cleanPhone.isNotEmpty) ...{
          'phone': cleanPhone,
          if (phoneCountryCode != null && phoneCountryCode.isNotEmpty) 'phoneCountryCode': phoneCountryCode,
        } else if (email != null && email.isNotEmpty) ...{
          'email': email,
        },
      };

      final response = await _dioClient.dio.post(
        ApiEndpoints.verifyRegistrationOtp,
        data: payload,
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>;
        return VerifyRegistrationResultModel.fromJson(data);
      }
      throw const ServerException(message: 'Verification failed');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e, 'Invalid or expired OTP code.');
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg,
          defaultCooldownSeconds: AppConstants.otpLockoutSeconds,
        );
      }
      _throwCommonOrServerException(e, msg);
    }
  }

  @override
  Future<ResendOtpResultModel> resendRegistrationOtp({
    String? phone,
    String? phoneCountryCode,
    String? email,
  }) async {
    try {
      final cleanPhone = phone != null ? Formatters.sanitizePhoneNumber(phone) : null;
      final payload = <String, dynamic>{
        if (cleanPhone != null && cleanPhone.isNotEmpty) ...{
          'phone': cleanPhone,
          if (phoneCountryCode != null && phoneCountryCode.isNotEmpty) 'phoneCountryCode': phoneCountryCode,
        },
        if (email != null && email.isNotEmpty) 'email': email,
      };

      final response = await _dioClient.dio.post(
        ApiEndpoints.resendRegistrationOtp,
        data: payload,
      );
      if (response.statusCode == 200 && response.data != null) {
        final topMap = response.data is Map ? response.data as Map : null;
        final topMsg = topMap?['message']?.toString();
        final data = topMap?['data'] is Map<String, dynamic>
            ? topMap!['data'] as Map<String, dynamic>
            : Map<String, dynamic>.from(topMap ?? const {});
        return ResendOtpResultModel.fromJson(data, topLevelMessage: topMsg);
      }
      throw const ServerException(message: 'Failed to resend verification code');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e, 'Failed to resend code');
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg,
        );
      }
      _throwCommonOrServerException(e, msg);
    }
  }

  @override
  Future<SendResetOtpResultModel> forgotPassword(String identity, [String? phoneCountryCode]) async {
    try {
      final isEmail = identity.contains('@');
      final effectiveIdentity = isEmail ? identity.trim() : Formatters.sanitizePhoneNumber(identity);
      final dispatchIdentity = effectiveIdentity.isNotEmpty ? effectiveIdentity : identity.trim();
      final response = await _dioClient.dio.post(
        ApiEndpoints.forgotPassword,
        data: {
          'identifier': dispatchIdentity,
          if (isEmail) 'email': dispatchIdentity else 'phone': dispatchIdentity,
          'identity': dispatchIdentity,
          if (phoneCountryCode != null && phoneCountryCode.isNotEmpty) 'phoneCountryCode': phoneCountryCode,
        },
      );
      if (response.statusCode == 200 && response.data != null) {
        final topMap = response.data is Map ? response.data as Map : null;
        final topMsg = topMap?['message']?.toString();
        final data = topMap?['data'] is Map<String, dynamic>
            ? topMap!['data'] as Map<String, dynamic>
            : Map<String, dynamic>.from(topMap ?? const {});
        return SendResetOtpResultModel.fromJson(data, topLevelMessage: topMsg);
      }
      throw const ServerException(message: 'Failed to send reset code');
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e, 'Failed to send reset code');
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg,
        );
      }
      _throwCommonOrServerException(e, msg);
    }
  }

  @override
  Future<bool> resetPassword(String identity, String otp, String newPassword, [String? phoneCountryCode]) async {
    try {
      final isEmail = identity.contains('@');
      final effectiveIdentity = isEmail ? identity.trim() : Formatters.sanitizePhoneNumber(identity);
      final dispatchIdentity = effectiveIdentity.isNotEmpty ? effectiveIdentity : identity.trim();
      final response = await _dioClient.dio.post(
        ApiEndpoints.resetPassword,
        data: {
          'identifier': dispatchIdentity,
          if (isEmail) 'email': dispatchIdentity else 'phone': dispatchIdentity,
          'identity': dispatchIdentity,
          if (phoneCountryCode != null && phoneCountryCode.isNotEmpty) 'phoneCountryCode': phoneCountryCode,
          'otp': otp,
          'newPassword': newPassword,
        },
      );
      return response.statusCode == 200;
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e, 'Failed to reset password');
      if (e.response?.statusCode == 429) {
        throw RateLimitParser.fromDioException(
          e,
          fallbackMessage: msg,
          defaultCooldownSeconds: AppConstants.otpLockoutSeconds,
        );
      }
      _throwCommonOrServerException(e, msg);
    }
  }

  @override
  Future<String> refreshToken(String refreshToken) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.refreshToken,
        data: {'refreshToken': refreshToken},
      );
      final body = RateLimitParser.decodeBodyMap(response.data);
      final nestedData = body?['data'] is Map ? body!['data'] as Map : null;
      final nestedTokens = nestedData?['tokens'] is Map
          ? nestedData!['tokens'] as Map
          : (body?['tokens'] is Map ? body!['tokens'] as Map : null);

      for (final candidate in [
        nestedTokens?['accessToken'],
        nestedTokens?['token'],
        nestedData?['accessToken'],
        nestedData?['token'],
        body?['accessToken'],
        body?['token'],
      ]) {
        if (candidate is String && candidate.trim().isNotEmpty) {
          return candidate.trim();
        }
      }
      throw const ServerException(message: 'Session expired', statusCode: 401);
    } on DioException catch (e) {
      throw ServerException(
        message: _extractErrorMessage(e, 'Session expired'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  @override
  Future<void> logout() async {
    // Checklist Point 4: Mark rider offline before clearing auth session
    try {
      await _dioClient.dio.post(
        ApiEndpoints.status,
        data: {'isOnline': false},
      );
    } catch (_) {}
  }

  @override
  Future<bool> registerDeviceToken({
    required String token,
    required String deviceId,
    required String platform,
    String? deviceModel,
    String? appVersion,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.deviceToken,
        data: {
          'token': token,
          'deviceId': deviceId,
          'platform': platform,
          if (deviceModel != null) 'deviceModel': deviceModel,
          if (appVersion != null) 'appVersion': appVersion,
        },
      );
      return response.statusCode == 200;
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e, 'Failed to register device token');
      throw ServerException(message: msg, statusCode: e.response?.statusCode);
    }
  }

  @override
  Future<bool> unregisterDeviceToken({
    required String deviceId,
    String? token,
  }) async {
    try {
      final response = await _dioClient.dio.delete(
        ApiEndpoints.deviceToken,
        data: {
          'deviceId': deviceId,
          if (token != null) 'token': token,
        },
      );
      return response.statusCode == 200;
    } on DioException catch (e) {
      final msg = _extractErrorMessage(e, 'Failed to unregister device token');
      throw ServerException(message: msg, statusCode: e.response?.statusCode);
    }
  }
}
