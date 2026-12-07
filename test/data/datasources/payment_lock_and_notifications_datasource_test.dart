import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:mocktail/mocktail.dart';
import 'package:meeem_rider/core/constants/api_endpoints.dart';
import 'package:meeem_rider/core/error/exceptions.dart';
import 'package:meeem_rider/core/network/dio_client.dart';
import 'package:meeem_rider/data/datasources/notifications_remote_datasource.dart';
import 'package:meeem_rider/data/datasources/profile_remote_datasource.dart';
import 'package:meeem_rider/data/models/payout_info_model.dart';
import 'package:meeem_rider/domain/entities/payment_lock_entity.dart';
import 'package:meeem_rider/domain/entities/payout_info_entity.dart';

class MockDioClient extends Mock implements DioClient {}
class MockDio extends Mock implements Dio {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockDioClient mockDioClient;
  late MockDio mockDio;
  late ProfileRemoteDataSourceImpl profileDataSource;
  late NotificationsRemoteDataSourceImpl notificationsDataSource;

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => '.',
    );
    await GetStorage.init();
  });

  setUp(() {
    mockDioClient = MockDioClient();
    mockDio = MockDio();
    when(() => mockDioClient.dio).thenReturn(mockDio);
    profileDataSource = ProfileRemoteDataSourceImpl(mockDioClient);
    notificationsDataSource = NotificationsRemoteDataSourceImpl(mockDioClient);
  });

  group('ApiEndpoints Partner & v1 Notifications Whitelist', () {
    test('isDocumentedEndpoint allows partner payment-change-request and v1 notifications', () {
      expect(
        ApiEndpoints.isPartnerEndpoint(
          'https://www.meeemsl.com/mobileapi/partner/payment-change-request',
        ),
        isTrue,
      );
      expect(
        ApiEndpoints.isV1NotificationsEndpoint(
          'https://www.meeemsl.com/mobileapi/v1/notifications?limit=30',
        ),
        isTrue,
      );
      expect(
        ApiEndpoints.isV1NotificationsEndpoint(
          'https://www.meeemsl.com/mobileapi/v1/notifications/unread-count',
        ),
        isTrue,
      );
      expect(
        ApiEndpoints.isDocumentedEndpoint(
          'https://www.meeemsl.com/mobileapi/partner/payment-change-request',
        ),
        isTrue,
      );
      expect(
        ApiEndpoints.isDocumentedEndpoint(
          'https://www.meeemsl.com/mobileapi/v1/notifications',
        ),
        isTrue,
      );
      expect(
        ApiEndpoints.isPart1Endpoint('/mobileapi/partner/payment-change-request'),
        isFalse,
      );
    });
  });

  group('ProfileRemoteDataSourceImpl Payment Lock', () {
    test('updatePayoutInfo throws ServerException(403) when backend returns 403', () async {
      const payout = PayoutInfoModel(
        paymentOption: PaymentOption.bank,
        bankName: 'Rokel Bank',
        accountHolderName: 'Mohamed Kamara',
        accountNumber: '123456',
      );

      when(() => mockDio.patch(ApiEndpoints.riderProfile, data: any(named: 'data')))
          .thenThrow(
        DioException(
          requestOptions: RequestOptions(path: ApiEndpoints.riderProfile),
          response: Response(
            requestOptions: RequestOptions(path: ApiEndpoints.riderProfile),
            statusCode: 403,
            data: {
              'success': false,
              'error': 'Payment & bank details are locked once your partner account is approved.',
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      await expectLater(
        profileDataSource.updatePayoutInfo(payout),
        throwsA(
          isA<ServerException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains('locked')),
        ),
      );
    });

    test('getPaymentChangeRequest parses overview from GET /mobileapi/partner/payment-change-request', () async {
      when(() => mockDio.get(ApiEndpoints.partnerPaymentChangeRequestUrl))
          .thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(
            path: ApiEndpoints.partnerPaymentChangeRequestUrl,
          ),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'partnerType': 'RIDER',
              'partnerId': 'cm_rider_1',
              'partnerName': 'Mohamed Kamara',
              'currentPayment': {
                'paymentOption': 'AfriMoney',
                'mobileNumber': '+23277000111',
                'agentNumber': 'AG-123',
              },
              'paymentLock': {
                'isAccepted': true,
                'isLocked': true,
                'lockStatus': 'LOCKED',
                'officialSupportEmail': 'support@meeemsl.com',
              },
              'recentRequests': [],
            },
          },
        ),
      );

      final overview = await profileDataSource.getPaymentChangeRequest();
      expect(overview.paymentLock.lockStatus, PaymentLockStatus.locked);
      expect(overview.currentPayment?.paymentOption, PaymentOption.afriMoney);
      expect(overview.currentPayment?.mobileNumber, '+23277000111');
    });

    test('submitPaymentChangeRequest posts reason & requesterEmail', () async {
      when(
        () => mockDio.post(
          ApiEndpoints.partnerPaymentChangeRequestUrl,
          data: {'reason': 'Lost old SIM card', 'requesterEmail': 'r@meeem.com'},
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(
            path: ApiEndpoints.partnerPaymentChangeRequestUrl,
          ),
          statusCode: 200,
          data: {
            'success': true,
            'message': 'Submitted',
            'data': {
              'request': {
                'id': 'req_1',
                'status': 'PENDING',
                'reason': 'Lost old SIM card',
              },
              'paymentLock': {
                'isAccepted': true,
                'isLocked': true,
                'lockStatus': 'PENDING_REQUEST',
                'pendingRequest': {
                  'id': 'req_1',
                  'reason': 'Lost old SIM card',
                },
                'officialSupportEmail': 'support@meeemsl.com',
              },
            },
          },
        ),
      );

      final result = await profileDataSource.submitPaymentChangeRequest(
        reason: 'Lost old SIM card',
        requesterEmail: 'r@meeem.com',
      );
      expect(result.paymentLock.lockStatus, PaymentLockStatus.pendingRequest);
      expect(result.request.id, 'req_1');
    });
  });

  group('NotificationsRemoteDataSourceImpl', () {
    test('fetches notifications, marks as read, and fetches unread count', () async {
      when(
        () => mockDio.get(
          ApiEndpoints.v1NotificationsUrl,
          queryParameters: {'limit': 30},
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ApiEndpoints.v1NotificationsUrl),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'notifications': [
                {
                  'id': 'n1',
                  'title': 'Payment Info Change Approved',
                  'body': 'Approved',
                  'type': 'PAYMENT_CHANGE_APPROVED',
                  'isRead': false,
                  'createdAt': '2026-12-02T07:30:00.000Z',
                },
              ],
              'unread_count': 1,
            },
          },
        ),
      );

      when(
        () => mockDio.post(
          ApiEndpoints.v1NotificationsUrl,
          data: {'markAll': true},
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ApiEndpoints.v1NotificationsUrl),
          statusCode: 200,
          data: {
            'success': true,
            'data': {'unread_count': 0},
          },
        ),
      );

      when(() => mockDio.get(ApiEndpoints.v1NotificationsUnreadCountUrl))
          .thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(
            path: ApiEndpoints.v1NotificationsUnreadCountUrl,
          ),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'unread_count': 2,
              'in_app_unread_count': 2,
              'has_critical': false,
            },
          },
        ),
      );

      final inbox = await notificationsDataSource.getNotifications();
      expect(inbox.unreadCount, 1);
      expect(inbox.notifications.first.id, 'n1');

      final afterMark = await notificationsDataSource.markAsRead(markAll: true);
      expect(afterMark, 0);

      final count = await notificationsDataSource.getUnreadCount();
      expect(count.unreadCount, 2);
    });
  });
}
