import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:get_storage/get_storage.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_constants.dart';

/// MockInterceptor intercepts Dio HTTP calls in demo/mock mode
/// to return realistic mock JSON responses conforming to
/// MEEEM Delivery Network — Rider Mobile App API Doc (Part 1).
class MockInterceptor extends Interceptor {
  /// Test flag to simulate Single Active Driving Device 409 Conflict
  static bool simulateDeviceSwitchedConflict = false;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // Add artificial network latency for realistic feel (250ms)
    await Future.delayed(const Duration(milliseconds: 250));

    final path = options.path;

    // 2.1 Rider Self-Registration
    if (path.endsWith(ApiEndpoints.register)) {
      final name = options.data?['name'] ?? 'Ibrahim Koroma';
      final email = options.data?['email'] ?? 'rider.ibrahim@example.com';
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 201,
        data: {
          'success': true,
          'message': 'Registration successful. Please verify your email with the 6-digit OTP sent.',
          'data': {
            'userId': 'cm7user_${DateTime.now().millisecondsSinceEpoch}',
            'email': email,
            'name': name,
            'role': 'RIDER',
            'requiresVerification': true,
            'verificationDetails': {
              'method': 'OTP',
              'expiresIn': 600,
              'resendCooldown': 60,
            },
            'verifyUrl': '/mobileapi/rider/auth/verify-otp',
          }
        },
      ));
    }

    // 2.2 Verify Registration OTP
    if (path.endsWith(ApiEndpoints.verifyRegistrationOtp)) {
      final email = options.data?['email'] ?? 'rider.ibrahim@example.com';
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Email verified successfully! You can now log in to complete your rider onboarding.',
          'data': {
            'email': email,
            'isEmailVerified': true,
            'loginAvailable': true,
            'onboardingCompleted': false,
          }
        },
      ));
    }

    // 2.3 Resend Registration OTP
    if (path.endsWith(ApiEndpoints.resendRegistrationOtp)) {
      final email = options.data?['email'] ?? 'rider.ibrahim@example.com';
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'New verification code has been sent.',
          'data': {
            'email': email,
            'expiresIn': 600,
            'resendCooldown': 60,
          }
        },
      ));
    }

    // 3.2 A) Phone OTP Send
    if (path.endsWith(ApiEndpoints.phoneOtpSend)) {
      final phone = options.data?['phone'] ?? '+23276123456';
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Login OTP sent to your phone.',
          'data': {
            'phone': phone,
            'expiresIn': 600,
            'resendCooldown': 60,
          }
        },
      ));
    }

    // 3.2 C) Email OTP Send
    if (path.endsWith(ApiEndpoints.emailOtpSend)) {
      final email = options.data?['email'] ?? 'rider@example.com';
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Login OTP sent to your email.',
          'data': {
            'email': email,
            'expiresIn': 600,
            'resendCooldown': 60,
          }
        },
      ));
    }

    // 3.1 Email & Password Login OR 3.2 B) Phone OTP Verify OR 3.2 C) Email OTP Verify
    if (path.endsWith(ApiEndpoints.login) ||
        path.endsWith(ApiEndpoints.phoneOtpVerify) ||
        path.endsWith(ApiEndpoints.emailOtpVerify)) {
      final email = options.data?['email'] ?? 'rider.ibrahim@example.com';
      final phone = options.data?['phone'] ?? '76123456';

      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Login successful',
          'data': {
            'user': {
              'id': 'cm7abc123000',
              'email': email,
              'name': 'Ibrahim Koroma',
              'role': 'RIDER',
              'phone': phone,
              'phoneCountryCode': '+232',
              'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
              'isEmailVerified': true,
              'createdAt': '2026-08-26T10:00:00.000Z',
            },
            'rider': {
              'id': 'cm7rider0001',
              'isApproved': true,
              'isSuspended': false,
              'status': 'APPROVED',
              'onboardingCompleted': true,
              'isFirstLogin': false,
              'vehicleType': '2_WHEELER',
              'vehicleTypes': ['2_WHEELER'],
              'vehicleName': 'Honda CB Shine 125',
              'vehicleNumber': 'SL-AA-9988',
              'drivingLicenseNo': 'DL-10928374',
              'profileImage': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
              'selectedZones': ['ZONE 1', 'ZONE 2'],
              'selectedLocations': ['NO 2 RIVER', 'BAW BAW', 'HAMILTON', 'LAKKA'],
            },
            'tokens': {
              'accessToken': 'mock_jwt_access_token_meeem_rider_2026',
              'refreshToken': 'mock_jwt_refresh_token_meeem_rider_2026',
              'expiresIn': 172800,
            },
            'sessionInfo': {
              'expiresIn': 172800,
              'tokenType': 'Bearer',
            }
          }
        },
      ));
    }

    // 3.3 Refresh JWT Tokens
    if (path.endsWith(ApiEndpoints.refreshToken)) {
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'accessToken': 'mock_refreshed_access_token_${DateTime.now().millisecondsSinceEpoch}',
            'expiresIn': 172800,
            'tokenType': 'Bearer',
          }
        },
      ));
    }

    // 4.1 Forgot Password Send OTP
    if (path.endsWith(ApiEndpoints.forgotPasswordSendOtp)) {
      final identifier = (options.data is Map ? options.data['identifier'] ?? options.data['email'] ?? options.data['phone'] : null)?.toString() ?? 'rider.ibrahim@example.com';
      final isEmail = identifier.contains('@');
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Password reset OTP has been sent to your email and phone.',
          'data': {
            'email': isEmail ? identifier : 'rider.ibrahim@example.com',
            'phone': !isEmail ? identifier : '+23276123456',
            'expiresIn': 600,
            'resendCooldown': 60,
          }
        },
      ));
    }

    // 4.2 Reset Password
    if (path.endsWith(ApiEndpoints.forgotPasswordReset)) {
      final identifier = (options.data is Map ? options.data['identifier'] ?? options.data['email'] ?? options.data['phone'] : null)?.toString() ?? 'rider.ibrahim@example.com';
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Password reset successful. You can now log in with your new password.',
          'data': {
            'email': identifier,
            'loginAvailable': true,
          }
        },
      ));
    }

    // 5.1 First-Time Onboarding
    if (path.endsWith(ApiEndpoints.onboarding)) {
      Map<String, dynamic> incoming = {};
      if (options.data is FormData) {
        final fd = options.data as FormData;
        for (final entry in fd.fields) {
          try {
            incoming[entry.key] = jsonDecode(entry.value);
          } catch (_) {
            incoming[entry.key] = entry.value;
          }
        }
      } else if (options.data is Map<String, dynamic>) {
        incoming = options.data as Map<String, dynamic>;
      }

      final vType = incoming['vehicleType']?.toString() ?? '2_WHEELER';
      final vName = incoming['vehicleName']?.toString() ?? 'Honda CB Shine 125';
      final vNumber = incoming['vehicleNumber']?.toString() ?? 'SL-AA-9988';
      final dlNo = incoming['drivingLicenseNo']?.toString() ?? 'DL-10928374';

      List<String> parseList(dynamic raw, List<String> fallback) {
        if (raw is List) return raw.map((e) => e.toString()).toList();
        if (raw is String) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is List) return decoded.map((e) => e.toString()).toList();
          } catch (_) {}
        }
        return fallback;
      }

      final sZones = parseList(incoming['selectedZones'], ['ZONE 1', 'ZONE 2']);
      final sLocs = parseList(incoming['selectedLocations'], ['NO 2 RIVER', 'BAW BAW']);

      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Rider onboarding completed successfully!',
          'data': {
            'onboardingCompleted': true,
            'rider': {
              'id': 'cm7rider0001',
              'isApproved': true,
              'status': 'APPROVED',
              'onboardingCompleted': true,
              'isFirstLogin': false,
              'vehicleType': vType,
              'vehicleTypes': [vType],
              'vehicleName': vName,
              'vehicleNumber': vNumber,
              'drivingLicenseNo': dlNo,
              'profileImage': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
              'drivingLicenseDoc': 'https://s3.amazonaws.com/meeem/docs/dl.png',
              'nationalIdDoc': 'https://s3.amazonaws.com/meeem/docs/id.png',
              'vehicleInsuranceDoc': 'https://s3.amazonaws.com/meeem/docs/ins.png',
              'selectedZones': sZones,
              'selectedLocations': sLocs,
              'paymentOption': incoming['paymentOption'] ?? 'Bank',
              'preferredPayoutMethod': incoming['preferredPayoutMethod'] ??
                  (incoming['paymentOption'] == 'Orange Money' || incoming['paymentOption'] == 'AfriMoney'
                      ? 'Mobile Wallet'
                      : 'Bank Transfer'),
              'bankName': incoming['bankName'] ??
                  (incoming['paymentOption'] != 'Orange Money' && incoming['paymentOption'] != 'AfriMoney'
                      ? 'Sierra Leone Commercial Bank'
                      : null),
              'bankAddress': incoming['bankAddress'],
              'accountHolderName': incoming['accountHolderName'] ?? incoming['accountHolder'],
              'accountNumber': incoming['accountNumber'],
              'bbanNumber': incoming['bbanNumber'] ?? incoming['routingNumber'],
              'branchName': incoming['branchName'],
              'mobileMoneyOption': incoming['mobileMoneyOption'] ??
                  (incoming['paymentOption'] == 'Orange Money' || incoming['paymentOption'] == 'AfriMoney'
                      ? incoming['paymentOption']
                      : null),
              'mobileNumber': incoming['mobileNumber'] ?? incoming['phone'],
              'agentNumber': incoming['agentNumber'],
            }
          }
        },
      ));
    }

    // 6.1 & 6.2 Profile GET and PATCH
    if (path.endsWith(ApiEndpoints.riderProfile)) {
      if (options.method == 'PATCH') {
        final patchData = options.data is Map ? options.data as Map : {};
        return _resolve(handler, Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'message': 'Profile updated successfully.',
            'data': {
              'rider': {
                'id': 'cm7rider0001',
                'isApproved': true,
                'isSuspended': false,
                'status': 'APPROVED',
                'vehicleType': patchData['vehicleType'] ?? '2_WHEELER',
                'vehicleTypes': [patchData['vehicleType'] ?? '2_WHEELER'],
                'vehicleName': patchData['vehicleName'] ?? 'Honda CB Shine 125 Super',
                'vehicleNumber': patchData['vehicleNumber'] ?? 'SL-AA-9988-NEW',
                'drivingLicenseNo': 'DL-10928374',
                'paymentOption': patchData['paymentOption'] ?? 'Bank',
                'preferredPayoutMethod': patchData['preferredPayoutMethod'] ??
                    (patchData['paymentOption'] == 'Orange Money' || patchData['paymentOption'] == 'AfriMoney'
                        ? 'Mobile Wallet'
                        : 'Bank Transfer'),
                'bankName': patchData['bankName'],
                'bankAddress': patchData['bankAddress'],
                'accountHolderName': patchData['accountHolderName'],
                'accountNumber': patchData['accountNumber'],
                'bbanNumber': patchData['bbanNumber'],
                'branchName': patchData['branchName'],
                'mobileMoneyOption': patchData['mobileMoneyOption'],
                'mobileNumber': patchData['mobileNumber'],
                'agentNumber': patchData['agentNumber'],
              }
            }
          },
        ));
      }

      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'user': {
              'id': 'cm7abc123000',
              'email': 'rider.ibrahim@example.com',
              'name': 'Ibrahim Koroma',
              'phone': '76123456',
              'phoneCountryCode': '+232',
              'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
              'isEmailVerified': true,
            },
            'rider': {
              'id': 'cm7rider0001',
              'isApproved': true,
              'isSuspended': false,
              'status': 'APPROVED',
              'totalTrips': 32,
              'walletBalance': 640.0,
              'rating': 4.9,
              'vehicleType': '2_WHEELER',
              'vehicleTypes': ['2_WHEELER'],
              'vehicleName': 'Honda CB Shine 125',
              'vehicleNumber': 'SL-AA-9988',
              'drivingLicenseNo': 'DL-10928374',
              'profileImage': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
              'selectedZones': ['ZONE 1', 'ZONE 2'],
              'selectedLocations': ['NO 2 RIVER', 'BAW BAW', 'HAMILTON', 'LAKKA'],
              'paymentOption': 'Bank',
              'preferredPayoutMethod': 'Bank Transfer',
              'bankName': 'Rokel Commercial Bank',
              'bankAddress': 'Freetown Central',
              'accountHolderName': 'Mohamed Kamara',
              'accountNumber': '012345678901',
              'bbanNumber': 'SL0010001000123456789',
              'branchName': 'Freetown Main',
              'mobileMoneyOption': null,
              'mobileNumber': null,
              'agentNumber': null,
            },
            'paymentLock': {
              'isAccepted': true,
              'isLocked': true,
              'lockStatus': 'LOCKED',
              'activeRequestId': null,
              'unlockExpiresAt': null,
              'pendingRequest': null,
              'lastRejectedRequest': null,
              'officialSupportEmail': 'support@meeemsl.com',
            },
          }
        },
      ));
    }

    // 7.1 & 7.2 Settings GET and POST
    if (path.endsWith(ApiEndpoints.settings)) {
      if (options.method == 'POST') {
        Map<String, dynamic> body = {};
        if (options.data is Map<String, dynamic>) {
          body = options.data as Map<String, dynamic>;
        } else if (options.data is FormData) {
          final fd = options.data as FormData;
          for (final f in fd.fields) {
            try {
              body[f.key] = jsonDecode(f.value);
            } catch (_) {
              body[f.key] = f.value;
            }
          }
        }

        // Validate password change if provided (Section 1 & 7.2 requirement: min 6 chars)
        final newPassword = body['newPassword']?.toString();
        if (newPassword != null && newPassword.isNotEmpty && newPassword.length < 6) {
          return _resolve(handler, Response(
            requestOptions: options,
            statusCode: 400,
            data: {
              'success': false,
              'error': 'Password must be at least 6 characters',
            },
          ));
        }

        final selectedZones = body['selectedZones'] is List
            ? (body['selectedZones'] as List).map((e) => e.toString()).toList()
            : ['ZONE 1', 'ZONE 2'];
        final selectedLocations = body['selectedLocations'] is List
            ? (body['selectedLocations'] as List).map((e) => e.toString()).toList()
            : ['NO 2 RIVER', 'BAW BAW'];

        return _resolve(handler, Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'message': 'Settings updated successfully!',
            'data': {
              'rider': {
                'id': 'cm7rider0001',
                'isApproved': true,
                'isSuspended': false,
                'status': 'APPROVED',
                'vehicleType': '2_WHEELER',
                'vehicleTypes': ['2_WHEELER'],
                'vehicleName': 'Honda CB Shine 125',
                'vehicleNumber': 'SL-AA-9988',
                'drivingLicenseNo': 'DL-10928374',
                'profileImage': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
                'selectedZones': selectedZones,
                'selectedLocations': selectedLocations,
                'paymentOption': body['paymentOption'] ?? 'Bank',
                'preferredPayoutMethod': body['preferredPayoutMethod'] ??
                    (body['paymentOption'] == 'Orange Money' || body['paymentOption'] == 'AfriMoney'
                        ? 'Mobile Wallet'
                        : 'Bank Transfer'),
                'bankName': body['bankName'],
                'bankAddress': body['bankAddress'],
                'accountHolderName': body['accountHolderName'],
                'accountNumber': body['accountNumber'],
                'bbanNumber': body['bbanNumber'],
                'branchName': body['branchName'],
                'mobileMoneyOption': body['mobileMoneyOption'],
                'mobileNumber': body['mobileNumber'],
                'agentNumber': body['agentNumber'],
              }
            }
          },
        ));
      }

      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'user': {
              'id': 'cm7abc123000',
              'email': 'rider.ibrahim@example.com',
              'name': 'Ibrahim Koroma',
              'phone': '76123456',
              'phoneCountryCode': '+232',
              'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
              'isEmailVerified': true,
            },
            'rider': {
              'id': 'cm7rider0001',
              'isApproved': true,
              'isSuspended': false,
              'status': 'APPROVED',
              'vehicleType': '2_WHEELER',
              'vehicleTypes': ['2_WHEELER'],
              'vehicleName': 'Honda CB Shine 125',
              'vehicleNumber': 'SL-AA-9988',
              'drivingLicenseNo': 'DL-10928374',
              'profileImage': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400',
              'selectedZones': ['ZONE 1', 'ZONE 2'],
              'selectedLocations': ['NO 2 RIVER', 'BAW BAW', 'HAMILTON', 'LAKKA'],
              'paymentOption': 'Bank',
              'preferredPayoutMethod': 'Bank Transfer',
              'bankName': 'Rokel Commercial Bank',
              'bankAddress': 'Freetown Central',
              'accountHolderName': 'Mohamed Kamara',
              'accountNumber': '012345678901',
              'bbanNumber': 'SL0010001000123456789',
              'branchName': 'Freetown Main',
              'mobileMoneyOption': null,
              'mobileNumber': null,
              'agentNumber': null,
            },
            'registeredDevices': [
              {
                'token': 'mock_fcm_token_1',
                'deviceId': 'android-uuid-1',
                'platform': 'android',
                'deviceModel': 'Samsung Galaxy S22',
                'lastActiveAt': '2026-08-26T12:00:00.000Z',
              },
              {
                'token': 'mock_fcm_token_2',
                'deviceId': 'iphone-uuid-2',
                'platform': 'ios',
                'deviceModel': 'iPhone 15 Pro',
                'lastActiveAt': '2026-08-27T10:30:00.000Z',
              }
            ],
            'paymentLock': {
              'isAccepted': true,
              'isLocked': true,
              'lockStatus': 'LOCKED',
              'activeRequestId': null,
              'unlockExpiresAt': null,
              'pendingRequest': null,
              'lastRejectedRequest': null,
              'officialSupportEmail': 'support@meeemsl.com',
            },
            // Part 3 Section 4.1 + Delivery Stats: Rider Settings & Stats
            'stats': {
              'totalEarnings': 640.00,
              'completedDeliveriesCount': 32,
              'activeDeliveriesCount': 1,
              'dailyDeliveriesCount': 4,
              'weeklyDeliveriesCount': 26,
              'monthlyDeliveriesCount': 34,
              'deliveryStats': {
                ...(_buildMockDeliveryStatsPayload()['summary'] as Map<String, dynamic>),
                'selectedRange': _buildMockDeliveryStatsPayload()['selectedRange'],
                'dailyBreakdown': _buildMockDeliveryStatsPayload()['dailyBreakdown'],
              },
            },
            'deliveryStats': {
              ...(_buildMockDeliveryStatsPayload()['summary'] as Map<String, dynamic>),
              'selectedRange': _buildMockDeliveryStatsPayload()['selectedRange'],
              'dailyBreakdown': _buildMockDeliveryStatsPayload()['dailyBreakdown'],
            },
          },
          'stats': {
            'totalEarnings': 640.00,
            'completedDeliveriesCount': 32,
            'activeDeliveriesCount': 1,
            'dailyDeliveriesCount': 4,
            'weeklyDeliveriesCount': 26,
            'monthlyDeliveriesCount': 34,
          }
        },
      ));
    }

    // 8.1 Delivery Zones & Hierarchical Locations
    if (path.endsWith(ApiEndpoints.zones)) {
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'totalZones': 4,
            'totalLocations': 15,
            'zones': [
              {
                'id': 'ZONE 1',
                'name': 'ZONE 1 (Western Rural)',
                'regions': [
                  {'name': 'NO 2 RIVER'},
                  {'name': 'BAW BAW'},
                  {'name': 'BIG WATER'},
                  {'name': 'JOHN OBEY'},
                  {'name': 'MAMA BEACH'},
                  {'name': 'TOKEH'},
                  {'name': 'YORK'},
                ]
              },
              {
                'id': 'ZONE 2',
                'name': 'ZONE 2 (Peninsula Area)',
                'regions': [
                  {'name': 'HAMILTON'},
                  {'name': 'LAKKA'},
                  {'name': 'SUSSEX'},
                  {'name': 'KIMBO VILLAGE'},
                ]
              },
              {
                'id': 'ZONE 3',
                'name': 'ZONE 3 (Central Business)',
                'regions': [
                  {'name': 'COTTON TREE'},
                  {'name': 'SIAKA STEVENS ST'},
                  {'name': 'CONNAUGHT'},
                ]
              },
              {
                'id': 'ZONE 4',
                'name': 'ZONE 4 (East End)',
                'regions': [
                  {'name': 'CLINE TOWN'},
                  {'name': 'KISSY'},
                  {'name': 'WELLINGTON'},
                ]
              }
            ]
          }
        },
      ));
    }

    // 9.1 & 9.2 Push Token Management
    if (path.endsWith(ApiEndpoints.deviceToken)) {
      if (options.method == 'DELETE') {
        return _resolve(handler, Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'message': 'Device token unregistered successfully.',
            'data': {
              'remainingDevicesCount': 0,
            }
          },
        ));
      }

      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Device token registered successfully for push notifications.',
          'data': {
            'registeredTokensCount': 1,
            'devices': [
              {
                'token': options.data?['token'] ?? 'mock_fcm_token_device',
                'deviceId': options.data?['deviceId'] ?? 'mock_device_uuid',
                'platform': options.data?['platform'] ?? 'android',
                'deviceModel': options.data?['deviceModel'] ?? 'Generic Phone',
                'lastActiveAt': DateTime.now().toIso8601String(),
                'createdAt': DateTime.now().toIso8601String(),
              }
            ]
          }
        },
      ));
    }

    // Logout
    if (path.endsWith(ApiEndpoints.logout)) {
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {'success': true, 'message': 'Logged out successfully'},
      ));
    }

    // Orders & Dashboard simulation fallback
    if (path.contains(ApiEndpoints.dashboardSummary)) {
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'todayEarnings': 148.50,
            'todayDeliveries': 9,
            'acceptanceRate': 96.5,
            'rating': 4.92,
            'onlineHours': 5.8,
            'weeklyEarnings': 892.20,
            'hasActiveOrder': true,
          }
        },
      ));
    }

    if (path.endsWith(ApiEndpoints.status) ||
        path.endsWith('/mobileapi/rider/status') ||
        path.contains('/rider/status/toggle')) {
      if (options.method.toUpperCase() == 'GET') {
        bool isOnline = false;
        try {
          isOnline = GetStorage().read<bool>(AppConstants.isOnlineKey) ?? false;
        } catch (_) {}
        return _resolve(handler, Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'riderId': 'cmtu3d10r000ab484p4rvanb8',
              'isOnline': isOnline,
              'operationalStatus': isOnline ? 'ONLINE' : 'OFFLINE',
              'lastLocationUpdate': DateTime.now().toUtc().toIso8601String(),
            },
          },
        ));
      }
      final isOnline = options.data is Map ? (options.data['isOnline'] ?? false) : false;
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'isOnline': isOnline,
          'message': isOnline ? 'You are now online' : 'You are now offline',
          'data': {
            'riderId': 'cmtu3d10r000ab484p4rvanb8',
            'isOnline': isOnline,
            'operationalStatus': isOnline ? 'ONLINE' : 'OFFLINE',
            'lastLocationUpdate': DateTime.now().toUtc().toIso8601String(),
          },
        },
      ));
    }

    // Part 2: 1.2 Fallback Background Telemetry (REST API)
    if (path.endsWith(ApiEndpoints.location) || path.endsWith('/mobileapi/rider/location')) {
      if (simulateDeviceSwitchedConflict) {
        return handler.reject(DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 409,
            data: {
              'success': false,
              'error': 'DEVICE_SWITCHED',
              'message': 'You have switched to another device. Tracking stopped on this device.',
              'shouldStopTracking': true,
            },
          ),
          type: DioExceptionType.badResponse,
        ), true);
      }
      final lat = options.data is Map ? (options.data['latitude'] ?? 26.3239) : 26.3239;
      final lng = options.data is Map ? (options.data['longitude'] ?? 89.4510) : 89.4510;
      final isOnline = options.data is Map ? (options.data['isOnline'] ?? false) : false;
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Location updated successfully',
          'data': {
            'id': 'cuid_rider_id',
            'currentLatitude': lat,
            'currentLongitude': lng,
            'isOnline': isOnline,
            'lastLocationUpdate': DateTime.now().toUtc().toIso8601String(),
          }
        },
      ));
    }

    // Part 6: Rider Revenue, Balance Ledger & Payout Requests Endpoints
    if (path.contains(ApiEndpoints.balanceTransactions) ||
        path.endsWith('/balance-transactions')) {
      return _resolve(handler, _handleBalanceTransactionsEndpoint(options));
    }

    if (path.contains(ApiEndpoints.payoutRequests) ||
        path.endsWith('/payout-requests')) {
      final resp = _handlePayoutRequestsEndpoint(options);
      if ((resp.statusCode ?? 200) >= 400) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: resp,
            type: DioExceptionType.badResponse,
          ),
          true,
        );
      }
      return _resolve(handler, resp);
    }

    if (path.contains(ApiEndpoints.deliveryStats) ||
        path.endsWith('/delivery-stats')) {
      final resp = _handleDeliveryStatsEndpoint(options);
      if ((resp.statusCode ?? 200) >= 400) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: resp,
            type: DioExceptionType.badResponse,
          ),
          true,
        );
      }
      return _resolve(handler, resp);
    }

    if (path.contains(ApiEndpoints.revenue) || path.endsWith('/revenue')) {
      final resp = _handleRevenueEndpoint(options);
      if ((resp.statusCode ?? 200) >= 400) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: resp,
            type: DioExceptionType.badResponse,
          ),
          true,
        );
      }
      return _resolve(handler, resp);
    }

    if (path.contains('/mobileapi/partner/payment-change-request') ||
        path.endsWith('/payment-change-request')) {
      final resp = _handlePaymentChangeRequestEndpoint(options);
      if ((resp.statusCode ?? 200) >= 400) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: resp,
            type: DioExceptionType.badResponse,
          ),
          true,
        );
      }
      return _resolve(handler, resp);
    }

    if (path.contains('/mobileapi/v1/notifications')) {
      return _resolve(handler, _handleV1NotificationsEndpoint(options));
    }

    // Part 2: Delivery Orders (Section 3, 4, 5, 6)
    if (path.contains('/orders')) {
      return _resolve(handler, _handleOrdersEndpoint(options));
    }

    if (path.contains(ApiEndpoints.earningsBreakdown)) {
      return _resolve(handler, Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'totalBalance': 284.50,
            'availableForPayout': 240.00,
            'pendingPayout': 44.50,
            'todayTips': 18.00,
            'weeklyBreakdown': [
              {'day': 'Mon', 'amount': 45.0, 'deliveries': 3},
              {'day': 'Tue', 'amount': 62.5, 'deliveries': 4},
              {'day': 'Wed', 'amount': 38.0, 'deliveries': 2},
              {'day': 'Thu', 'amount': 84.0, 'deliveries': 5},
              {'day': 'Fri', 'amount': 95.0, 'deliveries': 6},
              {'day': 'Sat', 'amount': 120.0, 'deliveries': 8},
              {'day': 'Sun', 'amount': 80.0, 'deliveries': 5},
            ]
          }
        },
      ));
    }

    // Legal: Terms & Conditions and Privacy Policy
    if (path.endsWith(ApiEndpoints.terms) || path.contains('/terms')) {
      final type = (options.queryParameters['type'] ?? options.queryParameters['tab'] ?? 'all').toString();
      return _resolve(handler, _buildMockTermsResponse(options, type));
    }

    // Default passthrough fallback
    return handler.next(options);
  }

  void _resolve(RequestInterceptorHandler handler, Response response) {
    handler.resolve(response, true);
  }

  /// Generates a realistic mock response for any endpoint,
  /// used by ApiInterceptor to block non-Part 1 endpoints from making network calls.
  static Response getMockResponse(RequestOptions options) {
    final path = options.path;

    if (path.endsWith(ApiEndpoints.terms) || path.contains('/terms')) {
      final type = (options.queryParameters['type'] ?? options.queryParameters['tab'] ?? 'all').toString();
      return _buildMockTermsResponse(options, type);
    }

    if (path.contains(ApiEndpoints.earningsBreakdown)) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'todayEarnings': 148.50,
            'weeklyEarnings': 892.20,
            'monthlyEarnings': 3420.00,
            'availablePayout': 240.00,
            'completedTrips': 45,
            'basePay': 720.00,
            'tips': 92.20,
            'surgeBonuses': 80.00,
            'dailyData': [
              {'day': 'Mon', 'amount': 45.0},
              {'day': 'Tue', 'amount': 62.5},
              {'day': 'Wed', 'amount': 38.0},
              {'day': 'Thu', 'amount': 84.0},
              {'day': 'Fri', 'amount': 95.0},
              {'day': 'Sat', 'amount': 120.0},
              {'day': 'Sun', 'amount': 80.0},
            ],
            'recentTransactions': [
              {
                'id': 'tx_1',
                'orderNumber': '#MM-8839',
                'amount': 14.80,
                'tip': 2.50,
                'date': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
                'type': 'trip_earnings',
                'status': 'completed',
              },
              {
                'id': 'tx_2',
                'orderNumber': '#MM-8831',
                'amount': 12.50,
                'tip': 3.00,
                'date': DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
                'type': 'trip_earnings',
                'status': 'completed',
              },
            ]
          }
        },
      );
    }

    if (path.contains(ApiEndpoints.requestPayout) || path.contains(ApiEndpoints.payoutHistory)) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {'success': true, 'message': 'Payout request processed successfully.'},
      );
    }

    if (path.contains(ApiEndpoints.payoutInfo)) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'methodType': 'bank',
            'bankName': 'Sierra Leone Commercial Bank',
            'accountNumber': '•••• 8829',
            'accountHolderName': 'Ibrahim Koroma',
            'routingNumber': '021000021',
          }
        },
      );
    }

    if (path.contains(ApiEndpoints.dashboardSummary)) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'todayEarnings': 148.50,
            'todayDeliveries': 9,
            'acceptanceRate': 96.5,
            'rating': 4.92,
            'onlineHours': 5.8,
            'weeklyEarnings': 892.20,
            'hasActiveOrder': false,
          }
        },
      );
    }

    if (path.endsWith(ApiEndpoints.status) ||
        path.endsWith('/mobileapi/rider/status') ||
        path.contains('/rider/status/toggle')) {
      if (options.method.toUpperCase() == 'GET') {
        bool isOnline = false;
        try {
          isOnline = GetStorage().read<bool>(AppConstants.isOnlineKey) ?? false;
        } catch (_) {}
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'riderId': 'cmtu3d10r000ab484p4rvanb8',
              'isOnline': isOnline,
              'operationalStatus': isOnline ? 'ONLINE' : 'OFFLINE',
              'lastLocationUpdate': DateTime.now().toUtc().toIso8601String(),
            },
          },
        );
      }
      final isOnline = options.data is Map ? (options.data['isOnline'] ?? false) : false;
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'isOnline': isOnline,
          'message': isOnline ? 'You are now online' : 'You are now offline',
          'data': {
            'riderId': 'cmtu3d10r000ab484p4rvanb8',
            'isOnline': isOnline,
            'operationalStatus': isOnline ? 'ONLINE' : 'OFFLINE',
            'lastLocationUpdate': DateTime.now().toUtc().toIso8601String(),
          },
        },
      );
    }

    // Part 6: Rider Revenue, Balance Ledger & Payout Requests Endpoints
    if (path.contains(ApiEndpoints.balanceTransactions) ||
        path.endsWith('/balance-transactions')) {
      return _handleBalanceTransactionsEndpoint(options);
    }

    if (path.contains(ApiEndpoints.payoutRequests) ||
        path.endsWith('/payout-requests')) {
      return _handlePayoutRequestsEndpoint(options);
    }

    if (path.contains(ApiEndpoints.deliveryStats) ||
        path.endsWith('/delivery-stats')) {
      return _handleDeliveryStatsEndpoint(options);
    }

    if (path.contains(ApiEndpoints.revenue) || path.endsWith('/revenue')) {
      return _handleRevenueEndpoint(options);
    }

    if (path.contains('/mobileapi/partner/payment-change-request') ||
        path.endsWith('/payment-change-request')) {
      return _handlePaymentChangeRequestEndpoint(options);
    }

    if (path.contains('/mobileapi/v1/notifications')) {
      return _handleV1NotificationsEndpoint(options);
    }

    // Part 2: Delivery Orders (Section 3, 4, 5, 6)
    if (path.contains('/orders')) {
      return _handleOrdersEndpoint(options);
    }

    // Part 2: 1.2 Fallback Background Telemetry (REST API)
    if (path.endsWith(ApiEndpoints.location) || path.endsWith('/mobileapi/rider/location')) {
      if (simulateDeviceSwitchedConflict) {
        return Response(
          requestOptions: options,
          statusCode: 409,
          data: {
            'success': false,
            'error': 'DEVICE_SWITCHED',
            'message': 'You have switched to another device. Tracking stopped on this device.',
            'shouldStopTracking': true,
          },
        );
      }
      final lat = options.data is Map ? (options.data['latitude'] ?? 26.3239) : 26.3239;
      final lng = options.data is Map ? (options.data['longitude'] ?? 89.4510) : 89.4510;
      final isOnline = options.data is Map ? (options.data['isOnline'] ?? false) : false;
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Location updated successfully',
          'data': {
            'id': 'cuid_rider_id',
            'currentLatitude': lat,
            'currentLongitude': lng,
            'isOnline': isOnline,
            'lastLocationUpdate': DateTime.now().toUtc().toIso8601String(),
          }
        },
      );
    }

    if (path.contains(ApiEndpoints.acceptOrder) ||
        path.contains(ApiEndpoints.declineOrder) ||
        path.contains(ApiEndpoints.updateOrderStatus) ||
        path.contains(ApiEndpoints.uploadProof) ||
        path.contains(ApiEndpoints.updateLocation) ||
        path.contains(ApiEndpoints.uploadDocument) ||
        path.contains(ApiEndpoints.operatingZones) ||
        path.contains(ApiEndpoints.updateVehicle) ||
        path.contains(ApiEndpoints.notifications) ||
        path.contains(ApiEndpoints.markNotificationRead) ||
        path.contains(ApiEndpoints.logout)) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {'success': true, 'message': 'Operation processed locally.'},
      );
    }

    // Default safe fallback
    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {'success': true, 'data': {}},
    );
  }

  /// Handles all Part 2 delivery order endpoints consistently for mock & demo modes.
  static Response _handleOrdersEndpoint(RequestOptions options) {
    final path = options.path;
    final method = options.method.toUpperCase();

    // 4.1 Accept Delivery Assignment: POST /orders/:id/accept
    if (path.endsWith('/accept')) {
      final assignmentId = path.split('/').reversed.skip(1).first;
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Delivery assignment accepted successfully',
          'data': {
            'assignment': {
              'id': assignmentId.isEmpty ? 'cuid_assignment_id' : assignmentId,
              'status': 'ACCEPTED',
              'acceptedAt': DateTime.now().toUtc().toIso8601String(),
            },
            'deliveryOtp': '582910',
          },
        },
      );
    }

    // 4.2 Decline Delivery Offer: POST /orders/:id/reject or /decline
    if (path.endsWith('/reject') || path.endsWith('/decline')) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Offer declined. Cascaded to next available rider.',
        },
      );
    }

    // 5.1, 5.2, 6.1 Status Updates & Cancellation: POST /orders/:id/status
    if (path.endsWith('/status')) {
      final Map<dynamic, dynamic> data = options.data is Map
          ? options.data as Map
          : (options.data is FormData
              ? Map.fromEntries((options.data as FormData).fields)
              : {});
      final status = data['status']?.toString() ?? 'ACCEPTED';
      final assignmentId = path.split('/').reversed.skip(1).first;

      if (status == 'CANCELLED_BY_RIDER') {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'cancelled': true,
            'message': 'Delivery status updated to CANCELLED_BY_RIDER',
            'data': {
              'id': assignmentId.isEmpty ? 'cuid_assignment_id' : assignmentId,
              'status': 'CANCELLED_BY_RIDER',
              'cancelledAt': DateTime.now().toUtc().toIso8601String(),
            },
          },
        );
      }

      if (status == 'PICKED_UP') {
        final List<String> pickupPhotos = [];
        if (options.data is FormData) {
          final formData = options.data as FormData;
          for (final f in formData.files) {
            pickupPhotos.add('https://storage.googleapis.com/meeemsl-staging/pickup-proofs/${f.value.filename ?? "pickup.jpg"}');
          }
        } else if (options.data is Map && (options.data as Map)['pickupPhotos'] is List) {
          for (final p in (options.data as Map)['pickupPhotos'] as List) {
            pickupPhotos.add(p.toString());
          }
        }
        if (pickupPhotos.isEmpty) {
          pickupPhotos.addAll([
            'https://storage.googleapis.com/meeemsl-staging/pickup-proofs/pickup-cmtwol9o-1.jpg',
            'https://storage.googleapis.com/meeemsl-staging/pickup-proofs/pickup-cmtwol9o-2.jpg',
          ]);
        }
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'message': 'Assignment status updated to PICKED_UP',
            'data': {
              'id': assignmentId.isEmpty ? 'cuid_assignment_id' : assignmentId,
              'orderId': 'cmtwognce00048grf3xuko4bu',
              'riderId': 'rider_12345',
              'status': 'PICKED_UP',
              'pickedUpAt': DateTime.now().toUtc().toIso8601String(),
              'pickupProofPhotos': pickupPhotos,
            },
          },
        );
      }

      if (status == 'DELIVERED') {
        final proofImage = data['proofImage']?.toString() ??
            'https://development.meeemsl.com/delivery-proofs/proof-123.jpg';
        final otp = data['otp']?.toString() ?? '482910';
        _markMockRevenueDelivered(assignmentId, proofImage, otp);
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'message': 'Delivery status updated to DELIVERED',
            'data': {
              'id': assignmentId.isEmpty ? 'cuid_assignment_id' : assignmentId,
              'status': 'DELIVERED',
              'deliveredAt': DateTime.now().toUtc().toIso8601String(),
              'deliveryProofImage': proofImage,
            },
          },
        );
      }

      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Delivery status updated to $status',
          'data': {
            'id': assignmentId.isEmpty ? 'cuid_assignment_id' : assignmentId,
            'status': status,
            'updatedAt': DateTime.now().toUtc().toIso8601String(),
          },
        },
      );
    }

    // Legacy compatibility handlers
    if (path.contains('/orders/active')) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': [
            _buildPart2OrderAssignment(
              id: 'ord_102948',
              orderNumber: 'meeem00000042',
              status: 'ACCEPTED',
            ),
          ],
        },
      );
    }

    if (path.contains('/orders/history')) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': [
            _buildPart2OrderAssignment(
              id: 'ord_102940',
              orderNumber: 'meeem00000030',
              status: 'DELIVERED',
            ),
          ],
        },
      );
    }

    if (path.contains('/orders/incoming')) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {'success': true, 'data': null},
      );
    }

    // 3.2 Single Delivery Order Snapshot: GET /orders/:id
    final uri = Uri.tryParse(path);
    final cleanPath = uri?.path ?? path;
    final segments = cleanPath.split('/').where((s) => s.isNotEmpty).toList();
    final ordersIdx = segments.indexOf('orders');
    if (ordersIdx != -1 &&
        segments.length > ordersIdx + 1 &&
        method == 'GET' &&
        !['active', 'history', 'incoming', 'details'].contains(segments[ordersIdx + 1])) {
      final orderOrAssignmentId = segments[ordersIdx + 1];
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': _buildPart2OrderAssignment(
            id: orderOrAssignmentId,
            orderNumber: 'meeem00000042',
            status: 'ACCEPTED',
          ),
        },
      );
    }

    // 3.1 Filtered Orders List: GET /orders?tab=active|offered|completed|all
    final tab = options.queryParameters['tab']?.toString() ?? 'active';
    if (tab == 'completed') {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'tab': tab,
          'count': 2,
          'data': [
            _buildPart2OrderAssignment(
              id: 'ord_102940',
              orderNumber: 'meeem00000030',
              status: 'DELIVERED',
              pickupName: 'Tokeh Seafood Shack',
              dropoffAddress: 'Baw Baw Point #2',
              riderEarnings: 15.00,
              subtotal: 420000,
            ),
            _buildPart2OrderAssignment(
              id: 'ord_102935',
              orderNumber: 'meeem00000021',
              status: 'DELIVERED',
              pickupName: 'Lakka Ocean Grill',
              dropoffAddress: 'Hamilton Village Center',
              riderEarnings: 13.50,
              subtotal: 385000,
            ),
          ],
        },
      );
    }

    if (tab == 'cancelled') {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'tab': tab,
          'count': 1,
          'data': [
            _buildPart2OrderAssignment(
              id: 'ord_102920',
              orderNumber: 'meeem00000015',
              status: 'CANCELLED_BY_RIDER',
              pickupName: 'Freetown Fresh Market',
              dropoffAddress: '88 Circular Road, Freetown',
              riderEarnings: 0.0,
              subtotal: 210000,
            ),
          ],
        },
      );
    }

    if (tab == 'all') {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'tab': tab,
          'count': 4,
          'data': [
            _buildPart2OrderAssignment(
              id: 'cuid_assignment_id',
              orderNumber: 'meeem00000042',
              status: 'ACCEPTED',
              pickupName: 'MEEEM Super Store',
              dropoffAddress: '14 Wilkinson Road, Freetown',
              riderEarnings: 14.80,
              subtotal: 450000,
            ),
            _buildPart2OrderAssignment(
              id: 'ord_102940',
              orderNumber: 'meeem00000030',
              status: 'DELIVERED',
              pickupName: 'Tokeh Seafood Shack',
              dropoffAddress: 'Baw Baw Point #2',
              riderEarnings: 15.00,
              subtotal: 420000,
            ),
            _buildPart2OrderAssignment(
              id: 'ord_102935',
              orderNumber: 'meeem00000021',
              status: 'DELIVERED',
              pickupName: 'Lakka Ocean Grill',
              dropoffAddress: 'Hamilton Village Center',
              riderEarnings: 13.50,
              subtotal: 385000,
            ),
            _buildPart2OrderAssignment(
              id: 'ord_102920',
              orderNumber: 'meeem00000015',
              status: 'CANCELLED_BY_RIDER',
              pickupName: 'Freetown Fresh Market',
              dropoffAddress: '88 Circular Road, Freetown',
              riderEarnings: 0.0,
              subtotal: 210000,
            ),
          ],
        },
      );
    }

    if (tab == 'offered') {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'tab': tab,
          'count': 1,
          'data': [
            _buildPart2OrderAssignment(
              id: 'ord_offer_99',
              orderNumber: 'meeem00000042',
              status: 'OFFERED',
              pickupName: 'Electronics Hub',
              dropoffAddress: '14 Wilkinson Road, Freetown',
              riderEarnings: 18.50,
              subtotal: 450000,
            ),
          ],
        },
      );
    }

    // Default 'active'
    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'success': true,
        'tab': 'active',
        'count': 1,
        'data': [
          _buildPart2OrderAssignment(
            id: 'cuid_assignment_id',
            orderNumber: 'meeem00000042',
            status: 'ACCEPTED',
            pickupName: 'MEEEM Super Store',
            dropoffAddress: '14 Wilkinson Road, Freetown',
            riderEarnings: 14.80,
            subtotal: 450000,
          ),
        ],
      },
    );
  }

  static Map<String, dynamic> _buildPart2OrderAssignment({
    required String id,
    required String orderNumber,
    required String status,
    String pickupName = 'MEEEM Super Store',
    String dropoffAddress = '14 Wilkinson Road, Freetown',
    double riderEarnings = 14.80,
    double subtotal = 450000.0,
    double distanceKm = 2.1,
    String deliveryOtp = '582910',
  }) {
    return {
      'id': id,
      'orderId': 'order_$id',
      'status': status,
      'dispatchMode': 'AUTO_CASCADE',
      'distanceKm': distanceKm,
      'offeredAt': DateTime.now().subtract(const Duration(minutes: 5)).toUtc().toIso8601String(),
      'acceptedAt': DateTime.now().subtract(const Duration(minutes: 4)).toUtc().toIso8601String(),
      'deliveryOtp': deliveryOtp,
      'riderEarnings': riderEarnings,
      'deliveryFee': riderEarnings,
      'deliveryEarning': riderEarnings,
      'earning': riderEarnings,
      'earningForThisDelivery': riderEarnings,
      'estimatedDurationMin': 15,
      'order': {
        'id': 'order_$id',
        'orderNumber': orderNumber,
        'totalAmount': subtotal,
        'subtotal': subtotal - 20000,
        'shipping': 20000,
        'paymentMethod': 'COD',
        'paymentStatus': 'PENDING',
        'shippingFullName': 'Fatmata Koroma',
        'shippingPhone': '+23276123456',
        'shippingAddressLine1': dropoffAddress,
        'shippingCity': 'Freetown',
        'seller': {
          'store': {'name': pickupName},
          'businessInfo': {
            'businessName': '$pickupName Ltd',
            'pocContact': '+23277987654',
            'street': '25 Siaka Stevens St',
            'city': 'Freetown',
            'latitude': 26.3239,
            'longitude': 89.4510,
          },
        },
        'items': [
          {
            'id': 'cuid_item_1',
            'quantity': 1,
            'price': subtotal,
            'productNameSnapshot': 'Samsung Galaxy A54',
            'product': {
              'name': 'Samsung Galaxy A54',
              'images': ['https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?w=400'],
            },
          },
        ],
      },
    };
  }

  static Map<String, dynamic> get _mockRiderBankDetails => {
        'paymentOption': 'Mobile Money',
        'preferredPayoutMethod': 'AfriMoney',
        'bankName': null,
        'accountHolderName': 'Ibrahim Koroma',
        'accountNumber': null,
        'mobileNumber': '077123456',
        'mobileMoneyOption': 'AfriMoney',
      };

  static const String _mockPayoutAccountSnapshot =
      'Method: Mobile Money • Holder: Ibrahim Koroma • Mobile: 077123456 • Wallet: AfriMoney';

  static Map<String, dynamic>? _mockPendingPayoutRequest;
  static double? _mockNetBalanceOverride;

  static final List<Map<String, dynamic>> _mockPayoutHistory = [
    {
      'id': 'req-uuid-1',
      'sellerSector': 'RIDER',
      'sellerId': 'rider-uuid-1',
      'requestedAmount': 30000.0,
      'status': 'DISBURSED',
      'sellerNote': 'Weekly delivery fee withdrawal',
      'payoutMethod': 'AfriMoney',
      'payoutAccountSnapshot': _mockPayoutAccountSnapshot,
      'payoutReference': 'AFRI-PAY-99881',
      'adminNote': 'Sent to AfriMoney 077123456',
      'requestedAt': DateTime.now()
          .subtract(const Duration(days: 2, hours: 3))
          .toUtc()
          .toIso8601String(),
      'disbursedAt': DateTime.now()
          .subtract(const Duration(days: 2, hours: 1))
          .toUtc()
          .toIso8601String(),
    },
  ];

  static final List<Map<String, dynamic>> _mockBalanceTransactions = [
    {
      'id': 'tx-uuid-1',
      'amount': 25000.0,
      'kind': 'CREDIT',
      'reason': 'DELIVERY_FULFILLED',
      'note':
          'Prepaid AfriMoney delivery fee credited for Order #meeem00000042',
      'createdAt': DateTime.now()
          .subtract(const Duration(hours: 2))
          .toUtc()
          .toIso8601String(),
      'assignmentId': 'cly1234567890',
      'orderId': 'order_abc123',
      'orderNumber': 'meeem00000042',
      'paymentMethod': 'AFRIMONEY',
      'settlementStatus': 'YET_TO_PAY',
    },
    {
      'id': 'tx-uuid-2',
      'amount': 20000.0,
      'kind': 'CREDIT',
      'reason': 'COD_DELIVERY_COLLECTED',
      'note':
          'COD delivery completed. Delivery fee NLe 20,000 collected in cash from customer for Order #meeem00000038 (Cash in Hand)',
      'createdAt': DateTime.now()
          .subtract(const Duration(days: 1, hours: 2, minutes: 40))
          .toUtc()
          .toIso8601String(),
      'assignmentId': 'cly5554443322',
      'orderId': 'order_ghi789',
      'orderNumber': 'meeem00000038',
      'paymentMethod': 'COD',
      'settlementStatus': 'COD_COLLECTED_BY_RIDER',
    },
    {
      'id': 'tx-uuid-3',
      'amount': 30000.0,
      'kind': 'DEBIT',
      'reason': 'PAYOUT_DISBURSED',
      'note': 'Disbursed NLe 30,000 via AfriMoney. Ref: AFRI-PAY-99881',
      'createdAt': DateTime.now()
          .subtract(const Duration(days: 2, hours: 1))
          .toUtc()
          .toIso8601String(),
      'assignmentId': null,
      'orderId': null,
      'orderNumber': null,
      'paymentMethod': null,
      'settlementStatus': null,
    },
    {
      'id': 'tx-uuid-4',
      'amount': 30000.0,
      'kind': 'CREDIT',
      'reason': 'DELIVERY_FULFILLED',
      'note':
          'Prepaid AfriMoney delivery fee credited for Order #meeem00000031',
      'createdAt': DateTime.now()
          .subtract(const Duration(days: 2, hours: 5))
          .toUtc()
          .toIso8601String(),
      'assignmentId': 'cly3131313131',
      'orderId': 'order_jkl012',
      'orderNumber': 'meeem00000031',
      'paymentMethod': 'AFRIMONEY',
      'settlementStatus': 'PAID_OUT',
    },
  ];

  static void resetPayoutMockState({double? netBalanceOverride}) {
    _mockPendingPayoutRequest = null;
    _mockNetBalanceOverride = netBalanceOverride;
    _mockPayoutHistory.removeWhere((item) => item['status'] == 'PENDING');
  }

  static final List<Map<String, dynamic>> _mockRevenueDeliveries = [
    {
      'id': 'cly1234567890',
      'assignmentId': 'cly1234567890',
      'orderId': 'order_abc123',
      'orderNumber': 'meeem00000042',
      'status': 'DELIVERED',
      'statusCategory': 'DELIVERED',
      'isDelivered': true,
      'paymentMethod': 'AFRIMONEY',
      'settlementStatus': 'YET_TO_PAY',
      'codAmountCollected': null,
      'payoutDisbursedAt': null,
      'payoutReference': null,
      'payoutMethod': null,
      'offeredAt': DateTime.now().subtract(const Duration(hours: 3)).toUtc().toIso8601String(),
      'acceptedAt': DateTime.now().subtract(const Duration(hours: 2, minutes: 55)).toUtc().toIso8601String(),
      'pickedUpAt': DateTime.now().subtract(const Duration(hours: 2, minutes: 30)).toUtc().toIso8601String(),
      'deliveredAt': DateTime.now().subtract(const Duration(hours: 2)).toUtc().toIso8601String(),
      'deliveryOtp': '482910',
      'deliveryProofImage': 'https://development.meeemsl.com/uploads/delivery-proofs/proof-123.jpg',
      'distanceKm': 4.2,
      'deliveryCharge': 25000.0,
      'totalAmount': 25000.0,
      'store': {
        'id': 'seller_xyz',
        'name': 'Kroo Town Electronics',
        'phone': '+23276112233',
        'address': '14 Kroo Town Road, Central, Freetown',
      },
      'customer': {
        'id': 'user_cust_01',
        'name': 'Amadu Kamara',
        'phone': '+23278990011',
        'dropAddress': '22 Siaka Stevens Street, Freetown',
      },
      'items': [
        {
          'id': 'item_line_01',
          'productId': 'prod_phone_case',
          'name': 'Heavy Duty Shockproof Case',
          'variantName': 'Black / iPhone 15 Pro',
          'quantity': 1,
          'price': 120000.0,
          'shippingAmount': 15000.0,
          'image': 'https://images.unsplash.com/photo-1541807084-5c52b6b3adef?w=300',
        },
        {
          'id': 'item_line_02',
          'productId': 'prod_screen_guard',
          'name': '9H Tempered Glass Screen Protector',
          'variantName': 'Pack of 2',
          'quantity': 2,
          'price': 60000.0,
          'shippingAmount': 10000.0,
          'image': 'https://images.unsplash.com/photo-1584438784894-089d6a62b8fa?w=300',
        },
      ],
      'totalItemsCount': 3,
    },
    {
      'id': 'cly9876543210',
      'assignmentId': 'cly9876543210',
      'orderId': 'order_def456',
      'orderNumber': 'meeem00000045',
      'status': 'OUT_FOR_DELIVERY',
      'statusCategory': 'IN_PROGRESS',
      'isDelivered': false,
      'paymentMethod': 'AFRIMONEY',
      'settlementStatus': 'PENDING',
      'codAmountCollected': null,
      'payoutDisbursedAt': null,
      'payoutReference': null,
      'payoutMethod': null,
      'offeredAt': DateTime.now().subtract(const Duration(minutes: 45)).toUtc().toIso8601String(),
      'acceptedAt': DateTime.now().subtract(const Duration(minutes: 40)).toUtc().toIso8601String(),
      'pickedUpAt': DateTime.now().subtract(const Duration(minutes: 20)).toUtc().toIso8601String(),
      'deliveredAt': null,
      'deliveryOtp': null,
      'deliveryProofImage': null,
      'distanceKm': 6.1,
      'deliveryCharge': 35000.0,
      'totalAmount': null,
      'store': {
        'id': 'seller_abc',
        'name': 'Lumley Fashion Store',
        'phone': '+23277889900',
        'address': '55 Lumley Beach Road, Freetown',
      },
      'customer': {
        'id': 'user_cust_02',
        'name': 'Fatmata Sesay',
        'phone': '+23276554433',
        'dropAddress': '12 Wilkinson Road, Freetown',
      },
      'items': [
        {
          'id': 'item_line_03',
          'productId': 'prod_dress',
          'name': 'Summer Floral Midi Dress',
          'variantName': 'Medium / Yellow',
          'quantity': 1,
          'price': 250000.0,
          'shippingAmount': 35000.0,
          'image': 'https://images.unsplash.com/photo-1515372039744-b8f02a3ae446?w=300',
        },
      ],
      'totalItemsCount': 1,
    },
    {
      'id': 'cly5554443322',
      'assignmentId': 'cly5554443322',
      'orderId': 'order_ghi789',
      'orderNumber': 'meeem00000038',
      'status': 'DELIVERED',
      'statusCategory': 'DELIVERED',
      'isDelivered': true,
      'paymentMethod': 'COD',
      'settlementStatus': 'COD_COLLECTED_BY_RIDER',
      'codAmountCollected': 190000.0,
      'payoutDisbursedAt': null,
      'payoutReference': null,
      'payoutMethod': null,
      'offeredAt': DateTime.now().subtract(const Duration(days: 1, hours: 4)).toUtc().toIso8601String(),
      'acceptedAt': DateTime.now().subtract(const Duration(days: 1, hours: 3, minutes: 50)).toUtc().toIso8601String(),
      'pickedUpAt': DateTime.now().subtract(const Duration(days: 1, hours: 3, minutes: 20)).toUtc().toIso8601String(),
      'deliveredAt': DateTime.now().subtract(const Duration(days: 1, hours: 2, minutes: 40)).toUtc().toIso8601String(),
      'deliveryOtp': '639201',
      'deliveryProofImage': 'https://development.meeemsl.com/uploads/delivery-proofs/proof-120.jpg',
      'distanceKm': 3.5,
      'deliveryCharge': 20000.0,
      'totalAmount': 20000.0,
      'store': {
        'id': 'seller_med',
        'name': 'Wilkinson Health Pharmacy',
        'phone': '+23278223344',
        'address': '8 Wilkinson Road, Freetown',
      },
      'customer': {
        'id': 'user_cust_03',
        'name': 'Mohamed Conteh',
        'phone': '+23276887766',
        'dropAddress': '4 Sanders Street, Central Freetown',
      },
      'items': [
        {
          'id': 'item_line_04',
          'productId': 'prod_vitamin_c',
          'name': 'Immune Support Vitamin C 1000mg',
          'variantName': '60 Tablets',
          'quantity': 2,
          'price': 85000.0,
          'shippingAmount': 20000.0,
          'image': 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=300',
        },
      ],
      'totalItemsCount': 2,
    },
    {
      'id': 'cly3131313131',
      'assignmentId': 'cly3131313131',
      'orderId': 'order_jkl012',
      'orderNumber': 'meeem00000031',
      'status': 'DELIVERED',
      'statusCategory': 'DELIVERED',
      'isDelivered': true,
      'paymentMethod': 'AFRIMONEY',
      'settlementStatus': 'PAID_OUT',
      'codAmountCollected': null,
      'payoutDisbursedAt': DateTime.now()
          .subtract(const Duration(days: 2, hours: 1))
          .toUtc()
          .toIso8601String(),
      'payoutReference': 'AFRI-PAY-99881',
      'payoutMethod': 'AfriMoney',
      'offeredAt': DateTime.now().subtract(const Duration(days: 2, hours: 6)).toUtc().toIso8601String(),
      'acceptedAt': DateTime.now().subtract(const Duration(days: 2, hours: 5, minutes: 50)).toUtc().toIso8601String(),
      'pickedUpAt': DateTime.now().subtract(const Duration(days: 2, hours: 5, minutes: 30)).toUtc().toIso8601String(),
      'deliveredAt': DateTime.now().subtract(const Duration(days: 2, hours: 5)).toUtc().toIso8601String(),
      'deliveryOtp': '774120',
      'deliveryProofImage': 'https://development.meeemsl.com/uploads/delivery-proofs/proof-118.jpg',
      'distanceKm': 5.0,
      'deliveryCharge': 30000.0,
      'totalAmount': 30000.0,
      'store': {
        'id': 'seller_home',
        'name': 'Freetown Home Appliances',
        'phone': '+23277554411',
        'address': '19 Pademba Road, Freetown',
      },
      'customer': {
        'id': 'user_cust_04',
        'name': 'Mariama Bangura',
        'phone': '+23278441122',
        'dropAddress': '10 Spur Road, Freetown',
      },
      'items': [
        {
          'id': 'item_line_05',
          'productId': 'prod_kettle',
          'name': 'Stainless Electric Kettle 1.7L',
          'variantName': 'Silver',
          'quantity': 1,
          'price': 320000.0,
          'shippingAmount': 30000.0,
          'image': null,
        },
      ],
      'totalItemsCount': 1,
    },
  ];

  static double _computeMockNetBalance() {
    if (_mockNetBalanceOverride != null) return _mockNetBalanceOverride!;
    double balance = 0.0;
    for (final del in _mockRevenueDeliveries) {
      if (del['isDelivered'] == true &&
          del['paymentMethod'] == 'AFRIMONEY' &&
          del['settlementStatus'] == 'YET_TO_PAY') {
        balance += (del['deliveryCharge'] as num?)?.toDouble() ?? 0.0;
      }
    }
    return balance;
  }

  static void _markMockRevenueDelivered(String assignmentId, String? proofImage, String? otp) {
    for (final del in _mockRevenueDeliveries) {
      if (del['assignmentId'] == assignmentId || del['id'] == assignmentId || del['isDelivered'] == false) {
        final isPrepaid = del['paymentMethod'] == 'AFRIMONEY';
        del['status'] = 'DELIVERED';
        del['statusCategory'] = 'DELIVERED';
        del['isDelivered'] = true;
        del['settlementStatus'] = isPrepaid ? 'YET_TO_PAY' : 'COD_COLLECTED_BY_RIDER';
        del['totalAmount'] = del['deliveryCharge'];
        del['deliveredAt'] = DateTime.now().toUtc().toIso8601String();
        if (proofImage != null) del['deliveryProofImage'] = proofImage;
        if (otp != null) del['deliveryOtp'] = otp;
        break;
      }
    }
  }

  static Map<String, dynamic> _buildMockDeliveryStatsPayload({
    String period = 'week',
    String? startDateStr,
    String? endDateStr,
    bool includeBreakdown = true,
  }) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    final daily = {
      'label': 'Daily (Today)',
      'period': 'today',
      'deliveredCount': 4,
      'inProgressCount': 1,
      'offeredCount': 0,
      'cancelledCount': 0,
      'totalAssignedCount': 5,
      'earnings': 120.5,
      'prepaidEarnings': 70.0,
      'codEarnings': 50.5,
      'startDate': todayStart.toUtc().toIso8601String(),
      'endDate': todayEnd.toUtc().toIso8601String(),
    };
    final weekly = {
      'label': 'Weekly (Last 7 Days)',
      'period': 'week',
      'deliveredCount': 26,
      'inProgressCount': 1,
      'offeredCount': 0,
      'cancelledCount': 2,
      'totalAssignedCount': 29,
      'earnings': 815.0,
      'prepaidEarnings': 500.0,
      'codEarnings': 315.0,
      'startDate': todayStart.subtract(const Duration(days: 6)).toUtc().toIso8601String(),
      'endDate': todayEnd.toUtc().toIso8601String(),
    };
    final mondayOffset = (now.weekday - DateTime.monday) % 7;
    final thisWeek = {
      'label': 'This Week (Mon-Today)',
      'period': 'this_week',
      'deliveredCount': 11,
      'inProgressCount': 1,
      'offeredCount': 0,
      'cancelledCount': 0,
      'totalAssignedCount': 12,
      'earnings': 340.0,
      'prepaidEarnings': 220.0,
      'codEarnings': 120.0,
      'startDate': todayStart.subtract(Duration(days: mondayOffset)).toUtc().toIso8601String(),
      'endDate': todayEnd.toUtc().toIso8601String(),
    };
    final monthly = {
      'label': 'Monthly (This Month)',
      'period': 'month',
      'deliveredCount': 34,
      'inProgressCount': 1,
      'offeredCount': 0,
      'cancelledCount': 2,
      'totalAssignedCount': 37,
      'earnings': 1060.0,
      'prepaidEarnings': 640.0,
      'codEarnings': 420.0,
      'startDate': DateTime(now.year, now.month, 1).toUtc().toIso8601String(),
      'endDate': todayEnd.toUtc().toIso8601String(),
    };
    final last30Days = {
      'label': 'Last 30 Days',
      'period': 'last_30_days',
      'deliveredCount': 98,
      'inProgressCount': 1,
      'offeredCount': 0,
      'cancelledCount': 5,
      'totalAssignedCount': 104,
      'earnings': 2980.0,
      'prepaidEarnings': 1800.0,
      'codEarnings': 1180.0,
      'startDate': todayStart.subtract(const Duration(days: 29)).toUtc().toIso8601String(),
      'endDate': todayEnd.toUtc().toIso8601String(),
    };
    final allTime = {
      'label': 'All Time',
      'period': 'all',
      'deliveredCount': 240,
      'inProgressCount': 1,
      'offeredCount': 0,
      'cancelledCount': 12,
      'totalAssignedCount': 253,
      'earnings': 7450.0,
      'prepaidEarnings': 4500.0,
      'codEarnings': 2950.0,
      'startDate': null,
      'endDate': null,
    };

    final isCustom = period == 'custom' ||
        (startDateStr != null && startDateStr.isNotEmpty) ||
        (endDateStr != null && endDateStr.isNotEmpty);

    final customBucket = isCustom
        ? {
            'label': 'Custom (${startDateStr ?? '...'} to ${endDateStr ?? 'Now'})',
            'period': 'custom',
            'deliveredCount': 18,
            'inProgressCount': 1,
            'offeredCount': 0,
            'cancelledCount': 1,
            'totalAssignedCount': 20,
            'earnings': 560.0,
            'prepaidEarnings': 350.0,
            'codEarnings': 210.0,
            'startDate': startDateStr,
            'endDate': endDateStr,
          }
        : null;

    Map<String, dynamic> selectedRange;
    if (isCustom && customBucket != null) {
      selectedRange = customBucket;
    } else if (period == 'today' || period == 'daily') {
      selectedRange = daily;
    } else if (period == 'this_week') {
      selectedRange = thisWeek;
    } else if (period == 'month' || period == 'monthly') {
      selectedRange = monthly;
    } else if (period == 'last_30_days') {
      selectedRange = last30Days;
    } else if (period == 'all') {
      selectedRange = allTime;
    } else {
      selectedRange = weekly;
    }

    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final breakdown = includeBreakdown
        ? List.generate(7, (idx) {
            final d = todayStart.subtract(Duration(days: 6 - idx));
            final yyyy = d.year.toString().padLeft(4, '0');
            final mm = d.month.toString().padLeft(2, '0');
            final dd = d.day.toString().padLeft(2, '0');
            final delivered = (idx % 3) + 2;
            return {
              'date': '$yyyy-$mm-$dd',
              'label': '${months[d.month - 1]} ${d.day}',
              'deliveredCount': delivered,
              'inProgressCount': idx == 6 ? 1 : 0,
              'offeredCount': 0,
              'cancelledCount': idx == 2 ? 1 : 0,
              'earnings': delivered * 32.5,
            };
          })
        : <Map<String, dynamic>>[];

    return {
      'filters': {
        'period': isCustom ? 'custom' : period,
        'startDate': selectedRange['startDate'],
        'endDate': selectedRange['endDate'],
        'isCustom': isCustom,
      },
      'summary': {
        'daily': daily,
        'weekly': weekly,
        'thisWeek': thisWeek,
        'monthly': monthly,
        'last30Days': last30Days,
        'allTime': allTime,
        'custom': customBucket,
      },
      'selectedRange': selectedRange,
      'dailyBreakdown': breakdown,
      'currency': 'NLe',
      'generatedAt': now.toUtc().toIso8601String(),
    };
  }

  static Response _handleDeliveryStatsEndpoint(RequestOptions options) {
    final period = options.queryParameters['period']?.toString().toLowerCase() ?? 'week';
    final startDateStr = options.queryParameters['startDate']?.toString();
    final endDateStr = options.queryParameters['endDate']?.toString();
    final includeBreakdown =
        options.queryParameters['includeBreakdown']?.toString().toLowerCase() != 'false';

    if (startDateStr != null &&
        startDateStr.isNotEmpty &&
        endDateStr != null &&
        endDateStr.isNotEmpty) {
      final s = DateTime.tryParse(startDateStr);
      final e = DateTime.tryParse(endDateStr);
      if (s == null || e == null) {
        return Response(
          requestOptions: options,
          statusCode: 400,
          data: {
            'success': false,
            'error': 'Invalid date format. Please use YYYY-MM-DD.',
          },
        );
      }
      if (s.isAfter(e)) {
        return Response(
          requestOptions: options,
          statusCode: 400,
          data: {
            'success': false,
            'error': 'Invalid date range: startDate cannot be after endDate.',
          },
        );
      }
    }

    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'success': true,
        'data': _buildMockDeliveryStatsPayload(
          period: period,
          startDateStr: startDateStr,
          endDateStr: endDateStr,
          includeBreakdown: includeBreakdown,
        ),
      },
    );
  }

  static Response _handleRevenueEndpoint(RequestOptions options) {
    final statusFilter = options.queryParameters['status']?.toString().toLowerCase() ?? 'all';
    final periodFilter = options.queryParameters['period']?.toString().toLowerCase() ?? 'all';
    final startDateStr = options.queryParameters['startDate']?.toString();
    final endDateStr = options.queryParameters['endDate']?.toString();
    final searchFilter = options.queryParameters['search']?.toString().toLowerCase().trim() ?? '';

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final weekStart = todayStart.subtract(const Duration(days: 6));
    final mondayOffset = (now.weekday - DateTime.monday) % 7;
    final thisWeekStart = todayStart.subtract(Duration(days: mondayOffset));
    final monthStart = DateTime(now.year, now.month, 1);
    final last30Start = todayStart.subtract(const Duration(days: 29));
    final customStart = startDateStr != null && startDateStr.isNotEmpty
        ? DateTime.tryParse(startDateStr)
        : null;
    final customEnd = endDateStr != null && endDateStr.isNotEmpty
        ? DateTime.tryParse(endDateStr)
        : null;
    if (customStart != null && customEnd != null && customStart.isAfter(customEnd)) {
      return Response(
        requestOptions: options,
        statusCode: 400,
        data: {
          'success': false,
          'error': 'Invalid date range: startDate cannot be after endDate.',
        },
      );
    }

    final filtered = _mockRevenueDeliveries.where((del) {
      // 1. Status Filter
      if (statusFilter == 'delivered' && del['isDelivered'] != true) return false;
      if (statusFilter == 'inprogress' && del['isDelivered'] == true) return false;

      // 2. Period Filter
      final dateStr = del['deliveredAt'] ?? del['offeredAt'];
      final date = dateStr != null ? DateTime.tryParse(dateStr.toString()) : null;
      if (date != null) {
        if (periodFilter == 'today' && date.isBefore(todayStart)) return false;
        if (periodFilter == 'yesterday' &&
            (date.isBefore(yesterdayStart) || !date.isBefore(todayStart))) {
          return false;
        }
        if (periodFilter == 'week' && date.isBefore(weekStart)) return false;
        if (periodFilter == 'this_week' && date.isBefore(thisWeekStart)) return false;
        if (periodFilter == 'month' && date.isBefore(monthStart)) return false;
        if (periodFilter == 'last_30_days' && date.isBefore(last30Start)) return false;
        if (periodFilter == 'custom' || customStart != null || customEnd != null) {
          if (customStart != null && date.isBefore(customStart)) return false;
          if (customEnd != null) {
            final endInclusive = DateTime(customEnd.year, customEnd.month, customEnd.day, 23, 59, 59, 999);
            if (date.isAfter(endInclusive)) return false;
          }
        }
      }

      // 3. Search Filter
      if (searchFilter.isNotEmpty) {
        final orderNum = del['orderNumber']?.toString().toLowerCase() ?? '';
        final storeName = del['store']?['name']?.toString().toLowerCase() ?? '';
        final custName = del['customer']?['name']?.toString().toLowerCase() ?? '';
        if (!orderNum.contains(searchFilter) &&
            !storeName.contains(searchFilter) &&
            !custName.contains(searchFilter)) {
          return false;
        }
      }

      return true;
    }).toList();

    double totalDeliveredRevenue = 0.0;
    double prepaidDeliveredRevenue = 0.0;
    double codDeliveredRevenue = 0.0;
    double codCashCollectedTotal = 0.0;
    double pendingInProgressRevenue = 0.0;
    int deliveredCount = 0;
    int inProgressCount = 0;

    for (final del in _mockRevenueDeliveries) {
      final charge = (del['deliveryCharge'] as num?)?.toDouble() ?? 0.0;
      if (del['isDelivered'] == true) {
        totalDeliveredRevenue += charge;
        deliveredCount++;
        if (del['paymentMethod'] == 'AFRIMONEY') {
          prepaidDeliveredRevenue += charge;
        } else {
          codDeliveredRevenue += charge;
          codCashCollectedTotal +=
              (del['codAmountCollected'] as num?)?.toDouble() ?? charge;
        }
      } else {
        pendingInProgressRevenue += charge;
        inProgressCount++;
      }
    }

    final netBalance = _computeMockNetBalance();

    final statsPayload = _buildMockDeliveryStatsPayload(
      period: periodFilter,
      startDateStr: startDateStr,
      endDateStr: endDateStr,
    );
    final isCustom = periodFilter == 'custom' ||
        (startDateStr != null && startDateStr.isNotEmpty) ||
        (endDateStr != null && endDateStr.isNotEmpty);

    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'success': true,
        'data': {
          'summary': {
            'netBalance': netBalance,
            'availablePayoutBalance': netBalance,
            'totalDeliveredRevenue': totalDeliveredRevenue,
            'prepaidDeliveredRevenue': prepaidDeliveredRevenue,
            'codDeliveredRevenue': codDeliveredRevenue,
            'codCashCollectedTotal': codCashCollectedTotal,
            'pendingInProgressRevenue': pendingInProgressRevenue,
            'deliveredCount': deliveredCount,
            'inProgressCount': inProgressCount,
            'totalDeliveriesCount': _mockRevenueDeliveries.length,
            'currency': 'NLe',
            'hasPendingPayoutRequest': _mockPendingPayoutRequest != null,
            'pendingPayoutRequest': _mockPendingPayoutRequest,
          },
          'riderBankDetails': _mockRiderBankDetails,
          'filters': {
            'status': statusFilter,
            'period': isCustom ? 'custom' : periodFilter,
            'startDate': startDateStr,
            'endDate': endDateStr,
            'isCustom': isCustom,
            'search': searchFilter,
          },
          'deliveryStats': {
            ...(statsPayload['summary'] as Map<String, dynamic>),
            'selectedRange': statsPayload['selectedRange'],
          },
          'dailyBreakdown': statsPayload['dailyBreakdown'],
          'count': filtered.length,
          'deliveries': filtered,
        },
      },
    );
  }

  static Response _handleBalanceTransactionsEndpoint(RequestOptions options) {
    final netBalance = _computeMockNetBalance();
    double creditsTotal = 0.0;
    double debitsTotal = 0.0;

    for (final tx in _mockBalanceTransactions) {
      final amount = (tx['amount'] as num?)?.toDouble() ?? 0.0;
      if (tx['kind'] == 'CREDIT') {
        creditsTotal += amount;
      } else if (tx['kind'] == 'DEBIT') {
        debitsTotal += amount;
      }
    }

    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'success': true,
        'data': {
          'netBalance': netBalance,
          'balanceCreditsTotal': creditsTotal,
          'balanceDebitsTotal': debitsTotal,
          'transactions': _mockBalanceTransactions,
        },
      },
    );
  }

  static Response _handlePayoutRequestsEndpoint(RequestOptions options) {
    final method = options.method.toUpperCase();
    final netBalance = _computeMockNetBalance();

    if (method == 'POST') {
      if (netBalance <= 0) {
        return Response(
          requestOptions: options,
          statusCode: 400,
          data: {
            'success': false,
            'error':
                'Insufficient balance. Your current net balance must be greater than SLE 0.00.',
          },
        );
      }

      if (_mockPendingPayoutRequest != null) {
        return Response(
          requestOptions: options,
          statusCode: 400,
          data: {
            'success': false,
            'error': 'A payout request is already pending disbursement by Admin.',
          },
        );
      }

      final body = options.data is Map ? options.data as Map : const {};
      final sellerNote = body['sellerNote']?.toString().trim();
      final newRequest = {
        'id': 'req-uuid-${DateTime.now().millisecondsSinceEpoch}',
        'sellerSector': 'RIDER',
        'sellerId': 'rider-uuid-1',
        'requestedAmount': netBalance,
        'status': 'PENDING',
        'sellerNote': (sellerNote != null && sellerNote.isNotEmpty) ? sellerNote : null,
        'payoutMethod': 'AfriMoney',
        'payoutAccountSnapshot': _mockPayoutAccountSnapshot,
        'payoutReference': null,
        'adminNote': null,
        'requestedAt': DateTime.now().toUtc().toIso8601String(),
        'disbursedAt': null,
      };
      _mockPendingPayoutRequest = newRequest;
      _mockPayoutHistory.insert(0, newRequest);

      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'payoutRequest': newRequest,
        },
      );
    }

    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'success': true,
        'netBalance': netBalance,
        'payoutMethod': 'AfriMoney',
        'payoutAccountSnapshot': _mockPayoutAccountSnapshot,
        'pendingRequest': _mockPendingPayoutRequest,
        'history': List<Map<String, dynamic>>.from(_mockPayoutHistory),
      },
    );
  }

  static Response _buildMockTermsResponse(RequestOptions options, String type) {
    final Map<String, dynamic> termsDoc = {
      'id': 'rider-terms-and-conditions',
      'slug': 'rider-terms',
      'title': 'Delivery Partner & Rider Terms and Conditions',
      'version': '1.0',
      'lastUpdated': 'September 2026',
      'summary': 'Comprehensive delivery partner agreement governing operational rights, tip pass-through, safety protocols, and commercial obligations on the MEEEM Delivery Network.',
      'highlights': [
        {
          'icon': 'Wallet',
          'title': '100% Tips Pass-Through',
          'description': 'Keep 100% of tips paid by customers in addition to standard delivery distance and base pay.'
        },
        {
          'icon': 'Clock',
          'title': 'Flexible Working Hours',
          'description': 'Operate on your own schedule with complete freedom to toggle Online or Offline at any time.'
        },
        {
          'icon': 'ShieldCheck',
          'title': 'Rider Safety & Support',
          'description': 'Dedicated courier safety assistance, real-time emergency protocol, and active order insurance.'
        },
        {
          'icon': 'Smartphone',
          'title': 'Direct Digital Payouts',
          'description': 'Automated settlements directly to your registered bank account or verified mobile money wallet.'
        }
      ],
      'sections': [
        {
          'id': 'eligibility',
          'number': '1',
          'title': 'Eligibility, Verification & Onboarding Requirements',
          'summary': 'Minimum legal standards, vehicle roadworthiness, and KYC identity verification required before activation.',
          'content': 'To register, operate, and maintain an active courier delivery profile on the MEEEM Platform, all delivery partners must satisfy the following verified standards:',
          'bullets': [
            'Be at least 18 years of age at the date of registration.',
            'Possess a valid national identification document (National ID card, Voter\'s Card, or Passport) issued by the Government of Sierra Leone or authorized jurisdiction.',
            'Hold a valid and unexpired Driver\'s License corresponding to your vehicle classification.',
            'Submit current vehicle registration documents and valid Roadworthiness / Fitness Certificates.',
            'Furnish proof of mandatory third-party motor vehicle insurance coverage where applicable.',
            'Successfully pass background verification and police clearance checks to ensure customer safety.',
            'Maintain a working smartphone running Android 8.0+ or iOS 13.0+ with cellular data, active GPS location hardware, and SMS/calling capability.'
          ]
        },
        {
          'id': 'relationship',
          'number': '2',
          'title': 'Independent Contractor Relationship',
          'summary': 'Classification of riders as independent delivery partners rather than direct employees.',
          'content': 'Your engagement with MEEEM operates under a mutual, arms-length independent commercial contractor framework:',
          'bullets': [
            'Couriers retain sole discretion over when, where, and how long they choose to log in and accept delivery orders.',
            'Nothing in this agreement constitutes an employer-employee, agency, partnership, or joint venture relationship.',
            'You are solely responsible for personal tax compliance, statutory social security, and self-employed licensing duties.'
          ]
        },
        {
          'id': 'orders-delivery',
          'number': '3',
          'title': 'Order Dispatch, Acceptance & Delivery Milestones',
          'summary': 'Procedures governing incoming orders, mandatory OTP handoff, and photo proof of delivery.',
          'content': 'Couriers must adhere to standard dispatch workflows and digital verification milestones:',
          'bullets': [
            'Incoming order offers must be accepted within the 60-second countdown window before automatic re-dispatch.',
            'Pickup verification requires scanning or confirming package pickup from merchant stores.',
            'Drop-off completion strictly requires customer OTP verification or digital proof of delivery upload.'
          ]
        },
        {
          'id': 'fare-tips-payout',
          'number': '4',
          'title': 'Delivery Fare Structure, 100% Tips & Payouts',
          'summary': 'Earnings calculation, bonuses, weekly automated settlements, and tips guarantee.',
          'content': 'Couriers receive guaranteed compensation based on transparent distance and milestone rates:',
          'bullets': [
            '100% of customer tips are passed directly to the delivering partner without any platform commission cuts.',
            'Weekly payouts are automatically processed to your designated Sierra Leone Commercial Bank account or Mobile Money wallet.',
            'Detailed earnings statements and transaction ledgers are accessible in real-time in the Rider App.'
          ]
        }
      ],
      'content': '<div class="legal-document">...</div>',
      'rawText': 'DELIVERY PARTNER & RIDER TERMS AND CONDITIONS...'
    };

    final Map<String, dynamic> privacyDoc = {
      'id': 'rider-privacy-policy',
      'slug': 'rider-privacy',
      'title': 'Delivery Partner & Rider Privacy Policy',
      'version': '1.0',
      'lastUpdated': 'September 2026',
      'summary': 'Comprehensive privacy disclosures detailing continuous background GPS telemetry, personal data encryption, and courier rights.',
      'highlights': [
        {
          'icon': 'MapPin',
          'title': 'Background GPS Tracking',
          'description': 'Continuous location collection while Online to assign nearby orders and calculate precise route ETA.'
        },
        {
          'icon': 'Lock',
          'title': 'Encrypted Payout Details',
          'description': 'Bank details and mobile money wallet numbers are encrypted at rest with military-grade AES-256.'
        },
        {
          'icon': 'PhoneCall',
          'title': 'Masked Number Privacy',
          'description': 'Phone numbers are masked when contacting customers to protect courier personal phone privacy.'
        },
        {
          'icon': 'UserCheck',
          'title': 'Your Data Rights',
          'description': 'Full rights to access, inspect, export earnings logs, or request account and data deletion.'
        }
      ],
      'sections': [
        {
          'id': 'scope-intro',
          'number': '1',
          'title': 'Scope & Purpose of this Policy',
          'summary': 'Applicability to delivery drivers, bicycle couriers, and logistics partners.',
          'content': 'This Rider Privacy Policy explains how MEEEM collects, uses, processes, and protects courier information.',
          'bullets': [
            'Applies to all registered delivery partners, applicants, and active contractors.',
            'Governs mobile device permissions, telemetry data, and background services.'
          ]
        },
        {
          'id': 'info-collected',
          'number': '2',
          'title': 'Information We Collect',
          'summary': 'Identity details, KYC vehicle records, location coordinates, and diagnostics.',
          'content': 'We collect necessary operational data to facilitate safe and verifiable deliveries:',
          'bullets': [
            'Personal identification (Full Name, Phone Number, Email, National Identification Number).',
            'Vehicle verification records and driver licensing details.',
            'Payment disbursement destination details (bank account or mobile money number).'
          ]
        },
        {
          'id': 'background-location',
          'number': '3',
          'title': 'Background Location Tracking Disclosure',
          'summary': 'Critical disclosure on continuous background location services.',
          'content': 'MEEEM Rider App collects real-time, high-precision location data even when the app is in the background or screen is locked:',
          'bullets': [
            'Location is collected continuously while the Rider App is running in the background when status is \'ONLINE\'.',
            'Used to assign nearby orders and calculate precise route ETA.',
            'Enables customer and merchant live tracking of approaching deliveries.',
            'Tracking immediately stops when marked \'OFFLINE\'.'
          ]
        },
        {
          'id': 'data-rights',
          'number': '4',
          'title': 'Courier Data Rights & Account Deletion',
          'summary': 'Empowering couriers to inspect records and request permanent data removal.',
          'content': 'Delivery partners retain comprehensive rights regarding their personal information:',
          'bullets': [
            'Inspect profile, vehicle records, and earnings statements directly in the Rider App.',
            'Request immediate correction of outdated contact details.',
            'Permanently request account and data deletion via the MEEEM Account Deletion page or in-app support.'
          ]
        }
      ],
      'content': '<div class="legal-document">...</div>',
      'rawText': 'DELIVERY PARTNER & RIDER PRIVACY POLICY...'
    };

    Map<String, dynamic> data = {};
    if (type == 'terms') {
      data = {'terms': termsDoc};
    } else if (type == 'privacy') {
      data = {'privacy': privacyDoc};
    } else {
      data = {'terms': termsDoc, 'privacy': privacyDoc};
    }

    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'success': true,
        'documentType': type,
        'data': data,
      },
    );
  }

  static Response _handlePaymentChangeRequestEndpoint(RequestOptions options) {
    if (options.method.toUpperCase() == 'POST') {
      final body = options.data is Map ? options.data as Map : {};
      final reason = (body['reason'] ?? '').toString().trim();
      if (reason.length < 5) {
        return Response(
          requestOptions: options,
          statusCode: 400,
          data: {
            'success': false,
            'error': 'Please explain why you need to update your payment / agent details (minimum 5 characters).',
          },
        );
      }
      final now = DateTime.now().toUtc().toIso8601String();
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'message': 'Official payment change request submitted. Admin has been notified via email, SMS, and dashboard notification.',
          'data': {
            'request': {
              'id': 'cm_req_mock_1',
              'userId': 'cm7abc123000',
              'partnerType': 'RIDER',
              'partnerId': 'cm7rider0001',
              'partnerName': 'Ibrahim Koroma',
              'status': 'PENDING',
              'reason': reason,
              'requesterEmail': body['requesterEmail'] ?? 'rider.ibrahim@example.com',
              'requesterPhone': '+23276123456',
              'createdAt': now,
              'updatedAt': now,
            },
            'paymentLock': {
              'isAccepted': true,
              'isLocked': true,
              'lockStatus': 'PENDING_REQUEST',
              'activeRequestId': null,
              'unlockExpiresAt': null,
              'pendingRequest': {
                'id': 'cm_req_mock_1',
                'reason': reason,
                'createdAt': now,
              },
              'lastRejectedRequest': null,
              'officialSupportEmail': 'support@meeemsl.com',
            },
          },
        },
      );
    }

    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'success': true,
        'data': {
          'partnerType': 'RIDER',
          'partnerId': 'cm7rider0001',
          'partnerName': 'Ibrahim Koroma',
          'currentPayment': {
            'paymentOption': 'Bank',
            'preferredPayoutMethod': 'Bank Transfer',
            'mobileMoneyOption': null,
            'mobileNumber': null,
            'agentNumber': null,
            'bankName': 'Rokel Commercial Bank',
            'bankAddress': 'Freetown Central',
            'accountHolderName': 'Mohamed Kamara',
            'accountNumber': '012345678901',
            'bbanNumber': 'SL0010001000123456789',
            'branchName': 'Freetown Main',
          },
          'paymentLock': {
            'isAccepted': true,
            'isLocked': true,
            'lockStatus': 'LOCKED',
            'activeRequestId': null,
            'unlockExpiresAt': null,
            'pendingRequest': null,
            'lastRejectedRequest': null,
            'officialSupportEmail': 'support@meeemsl.com',
          },
          'recentRequests': const [],
        },
      },
    );
  }

  static Response _handleV1NotificationsEndpoint(RequestOptions options) {
    final path = options.path;
    if (path.endsWith('/unread-count')) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'unread_count': 1,
            'in_app_unread_count': 1,
            'has_critical': false,
          },
        },
      );
    }

    if (options.method.toUpperCase() == 'POST') {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'unread_count': 0,
          },
        },
      );
    }

    return Response(
      requestOptions: options,
      statusCode: 200,
      data: {
        'success': true,
        'data': {
          'notifications': [
            {
              'id': 'cm_notif_mock_1',
              'userId': 'cm7abc123000',
              'title': 'Payment Info Change Approved',
              'body': 'Your request to update your payout details has been approved by Admin.',
              'type': 'PAYMENT_CHANGE_APPROVED',
              'link': '/rider/settings',
              'isRead': false,
              'readAt': null,
              'metadata': {
                'requestId': 'cm_req_mock_1',
                'partnerType': 'RIDER',
                'status': 'APPROVED',
              },
              'createdAt': DateTime.now().subtract(const Duration(minutes: 10)).toUtc().toIso8601String(),
            },
          ],
          'unread_count': 1,
        },
      },
    );
  }
}
