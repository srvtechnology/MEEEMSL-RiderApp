import 'dart:convert';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:meeem_rider/core/services/notification_service.dart';
import 'package:meeem_rider/domain/entities/document_entity.dart';
import 'package:meeem_rider/domain/entities/notification_entity.dart';
import 'package:meeem_rider/domain/entities/operating_zone_entity.dart';
import 'package:meeem_rider/domain/entities/payment_lock_entity.dart';
import 'package:meeem_rider/domain/entities/payout_info_entity.dart';
import 'package:meeem_rider/domain/entities/rider_entity.dart';
import 'package:meeem_rider/domain/entities/rider_settings_entity.dart';
import 'package:meeem_rider/domain/usecases/notifications/get_notifications_usecase.dart';
import 'package:meeem_rider/domain/usecases/notifications/mark_notification_read_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/get_documents_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/get_operating_zones_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/get_payment_change_request_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/get_payout_info_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/get_profile_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/get_settings_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/submit_payment_change_request_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/update_operating_zones_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/update_payout_info_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/update_profile_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/update_settings_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/update_vehicle_usecase.dart';
import 'package:meeem_rider/domain/usecases/profile/upload_document_usecase.dart';
import 'package:meeem_rider/presentation/modules/notifications/controllers/notifications_controller.dart';
import 'package:meeem_rider/presentation/modules/notifications/views/notifications_view.dart';
import 'package:meeem_rider/presentation/modules/profile/controllers/profile_controller.dart';
import 'package:meeem_rider/presentation/modules/profile/views/payout_info_view.dart';

class MockGetProfileUseCase extends Mock implements GetProfileUseCase {}
class MockUpdateProfileUseCase extends Mock implements UpdateProfileUseCase {}
class MockGetDocumentsUseCase extends Mock implements GetDocumentsUseCase {}
class MockUploadDocumentUseCase extends Mock implements UploadDocumentUseCase {}
class MockGetOperatingZonesUseCase extends Mock implements GetOperatingZonesUseCase {}
class MockUpdateOperatingZonesUseCase extends Mock implements UpdateOperatingZonesUseCase {}
class MockGetPayoutInfoUseCase extends Mock implements GetPayoutInfoUseCase {}
class MockUpdatePayoutInfoUseCase extends Mock implements UpdatePayoutInfoUseCase {}
class MockUpdateVehicleUseCase extends Mock implements UpdateVehicleUseCase {}
class MockGetSettingsUseCase extends Mock implements GetSettingsUseCase {}
class MockUpdateSettingsUseCase extends Mock implements UpdateSettingsUseCase {}
class MockGetPaymentChangeRequestUseCase extends Mock implements GetPaymentChangeRequestUseCase {}
class MockSubmitPaymentChangeRequestUseCase extends Mock implements SubmitPaymentChangeRequestUseCase {}
class MockGetNotificationsUseCase extends Mock implements GetNotificationsUseCase {}
class MockMarkNotificationReadUseCase extends Mock implements MarkNotificationReadUseCase {}

class FakePayoutInfoEntity extends Fake implements PayoutInfoEntity {}

final List<int> _fontBytes = [
  0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x80, 0x00, 0x03, 0x00, 0x20
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  late ProfileController profileController;
  late MockGetProfileUseCase mockGetProfile;
  late MockUpdateProfileUseCase mockUpdateProfile;
  late MockGetDocumentsUseCase mockGetDocuments;
  late MockUploadDocumentUseCase mockUploadDocument;
  late MockGetOperatingZonesUseCase mockGetZones;
  late MockUpdateOperatingZonesUseCase mockUpdateZones;
  late MockGetPayoutInfoUseCase mockGetPayoutInfo;
  late MockUpdatePayoutInfoUseCase mockUpdatePayoutInfo;
  late MockUpdateVehicleUseCase mockUpdateVehicle;
  late MockGetSettingsUseCase mockGetSettings;
  late MockUpdateSettingsUseCase mockUpdateSettings;
  late MockGetPaymentChangeRequestUseCase mockGetPaymentChangeRequest;
  late MockSubmitPaymentChangeRequestUseCase mockSubmitPaymentChangeRequest;

  const tPayout = PayoutInfoEntity(
    paymentOption: PaymentOption.bank,
    preferredPayoutMethod: 'Bank Transfer',
    bankName: 'Rokel Commercial Bank',
    accountNumber: '0123456789',
    accountHolderName: 'Mohamed Kamara',
  );

  const tRider = RiderEntity(
    id: 'r1',
    name: 'Mohamed Kamara',
    phone: '+23276123456',
    email: 'rider@meeemsl.com',
    avatar: '',
    isOnline: true,
    approvalStatus: 'APPROVED',
    status: 'APPROVED',
    walletBalance: 100,
    totalTrips: 10,
    rating: 5.0,
  );

  setUpAll(() {
    registerFallbackValue(FakePayoutInfoEntity());
  });

  setUp(() {
    Get.testMode = true;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (ByteData? message) async {
      if (message == null) return null;
      final key = utf8.decode(message.buffer.asUint8List(message.offsetInBytes, message.lengthInBytes));
      if (key == 'AssetManifest.bin' || key == 'AssetManifest.bin.json') {
        final manifest = <String, List<Object?>>{
          'google_fonts/Inter-Regular.ttf': <Object?>[
            <String, Object?>{'asset': 'google_fonts/Inter-Regular.ttf'}
          ],
          'google_fonts/Inter-Medium.ttf': <Object?>[
            <String, Object?>{'asset': 'google_fonts/Inter-Medium.ttf'}
          ],
          'google_fonts/Inter-SemiBold.ttf': <Object?>[
            <String, Object?>{'asset': 'google_fonts/Inter-SemiBold.ttf'}
          ],
          'google_fonts/Inter-Bold.ttf': <Object?>[
            <String, Object?>{'asset': 'google_fonts/Inter-Bold.ttf'}
          ],
          'google_fonts/Poppins-Regular.ttf': <Object?>[
            <String, Object?>{'asset': 'google_fonts/Poppins-Regular.ttf'}
          ],
          'google_fonts/Poppins-SemiBold.ttf': <Object?>[
            <String, Object?>{'asset': 'google_fonts/Poppins-SemiBold.ttf'}
          ],
          'google_fonts/Poppins-Bold.ttf': <Object?>[
            <String, Object?>{'asset': 'google_fonts/Poppins-Bold.ttf'}
          ],
        };
        return const StandardMessageCodec().encodeMessage(manifest);
      }
      if (key == 'AssetManifest.json') {
        return ByteData.view(Uint8List.fromList(utf8.encode('{}')).buffer);
      }
      if (key == 'FontManifest.json') {
        return ByteData.view(Uint8List.fromList(utf8.encode('[]')).buffer);
      }
      if (key.endsWith('.ttf')) {
        return ByteData.view(Uint8List.fromList(_fontBytes).buffer);
      }
      return null;
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => '.',
    );

    mockGetProfile = MockGetProfileUseCase();
    mockUpdateProfile = MockUpdateProfileUseCase();
    mockGetDocuments = MockGetDocumentsUseCase();
    mockUploadDocument = MockUploadDocumentUseCase();
    mockGetZones = MockGetOperatingZonesUseCase();
    mockUpdateZones = MockUpdateOperatingZonesUseCase();
    mockGetPayoutInfo = MockGetPayoutInfoUseCase();
    mockUpdatePayoutInfo = MockUpdatePayoutInfoUseCase();
    mockUpdateVehicle = MockUpdateVehicleUseCase();
    mockGetSettings = MockGetSettingsUseCase();
    mockUpdateSettings = MockUpdateSettingsUseCase();
    mockGetPaymentChangeRequest = MockGetPaymentChangeRequestUseCase();
    mockSubmitPaymentChangeRequest = MockSubmitPaymentChangeRequestUseCase();

    when(() => mockGetProfile()).thenAnswer((_) async => const Right(tRider));
    when(() => mockGetDocuments()).thenAnswer((_) async => const Right(<DocumentEntity>[]));
    when(() => mockGetZones()).thenAnswer((_) async => const Right(<OperatingZoneEntity>[]));
    when(() => mockGetPayoutInfo()).thenAnswer((_) async => const Right(tPayout));
    when(() => mockGetSettings()).thenAnswer((_) async => const Right(RiderSettingsEntity(rider: tRider)));
    when(() => mockGetPaymentChangeRequest()).thenAnswer(
      (_) async => const Right(PaymentChangeRequestOverviewEntity()),
    );

    profileController = ProfileController(
      getProfileUseCase: mockGetProfile,
      updateProfileUseCase: mockUpdateProfile,
      getDocumentsUseCase: mockGetDocuments,
      uploadDocumentUseCase: mockUploadDocument,
      getOperatingZonesUseCase: mockGetZones,
      updateOperatingZonesUseCase: mockUpdateZones,
      getPayoutInfoUseCase: mockGetPayoutInfo,
      updatePayoutInfoUseCase: mockUpdatePayoutInfo,
      updateVehicleUseCase: mockUpdateVehicle,
      getSettingsUseCase: mockGetSettings,
      updateSettingsUseCase: mockUpdateSettings,
      getPaymentChangeRequestUseCase: mockGetPaymentChangeRequest,
      submitPaymentChangeRequestUseCase: mockSubmitPaymentChangeRequest,
    );

    profileController.riderProfile.value = tRider;
    profileController.payoutInfo.value = tPayout;
    Get.put<ProfileController>(profileController);
  });

  tearDown(() {
    NotificationService.onPaymentChangeNotification = null;
    Get.reset();
  });

  testWidgets('LOCKED state disables fields, displays support email & rejection note, and submits change request', (tester) async {
    const lockedOverview = PaymentChangeRequestOverviewEntity(
      currentPayment: tPayout,
      paymentLock: PaymentLockEntity(
        isAccepted: true,
        isLocked: true,
        lockStatus: PaymentLockStatus.locked,
        officialSupportEmail: 'support@meeemsl.com',
        lastRejectedRequest: RejectedPaymentChangeRequestEntity(
          id: 'req_old',
          adminNote: 'Please provide your registered wallet number.',
        ),
      ),
    );

    when(() => mockGetPaymentChangeRequest())
        .thenAnswer((_) async => const Right(lockedOverview));
    await profileController.loadPaymentChangeRequest();

    when(
      () => mockSubmitPaymentChangeRequest(
        reason: any(named: 'reason'),
        requesterEmail: any(named: 'requesterEmail'),
      ),
    ).thenAnswer(
      (_) async => const Right(
        SubmitPaymentChangeRequestResultEntity(
          message: 'Official payment change request submitted.',
          request: PaymentChangeRequestEntity(
            id: 'req_new',
            status: PaymentChangeRequestStatus.pending,
            reason: 'Switching to new Orange Money line',
          ),
          paymentLock: PaymentLockEntity(
            isAccepted: true,
            isLocked: true,
            lockStatus: PaymentLockStatus.pendingRequest,
            pendingRequest: PendingPaymentChangeRequestEntity(
              id: 'req_new',
              reason: 'Switching to new Orange Money line',
            ),
            officialSupportEmail: 'support@meeemsl.com',
          ),
        ),
      ),
    );

    await tester.pumpWidget(const GetMaterialApp(home: PayoutInfoView()));
    await tester.pumpAndSettle();

    expect(find.text('Payment Details Locked for Security'), findsOneWidget);
    expect(find.textContaining('support@meeemsl.com'), findsOneWidget);
    expect(find.text('Last Change Request Declined'), findsOneWidget);
    expect(
      find.text('Admin Note: Please provide your registered wallet number.'),
      findsOneWidget,
    );
    expect(find.text('Request Payment Change'), findsOneWidget);
    expect(find.text('Save Payout Details'), findsNothing);

    // Bank text field is disabled
    final bankField = tester.widget<TextField>(
      find.byWidgetPredicate((w) => w is TextField && w.controller?.text == 'Rokel Commercial Bank'),
    );
    expect(bankField.enabled, isFalse);

    // Open change request bottom sheet
    await tester.tap(find.text('Request Payment Change'));
    await tester.pumpAndSettle();

    expect(find.text('Official Support: support@meeemsl.com'), findsOneWidget);

    await tester.enterText(
      find.byWidgetPredicate((w) => w is TextField && (w.maxLines ?? 1) > 1),
      'Switching to new Orange Money line',
    );
    await tester.tap(find.text('Submit Official Request'));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    verify(
      () => mockSubmitPaymentChangeRequest(
        reason: 'Switching to new Orange Money line',
        requesterEmail: 'rider@meeemsl.com',
      ),
    ).called(1);

    expect(
      profileController.paymentLock.value?.lockStatus,
      PaymentLockStatus.pendingRequest,
    );
    expect(find.text('Pending Admin Confirmation'), findsWidgets);
    expect(find.text('Reason: Switching to new Orange Money line'), findsOneWidget);
  });

  testWidgets('UNLOCKED state enables fields, shows expiry banner, and re-locks after save', (tester) async {
    final expiresAt = DateTime.now().toUtc().add(const Duration(hours: 24));
    final unlockedOverview = PaymentChangeRequestOverviewEntity(
      currentPayment: tPayout,
      paymentLock: PaymentLockEntity(
        isAccepted: true,
        isLocked: false,
        lockStatus: PaymentLockStatus.unlocked,
        activeRequestId: 'req_1',
        unlockExpiresAt: expiresAt,
        officialSupportEmail: 'support@meeemsl.com',
      ),
    );
    const relockedOverview = PaymentChangeRequestOverviewEntity(
      currentPayment: tPayout,
      paymentLock: PaymentLockEntity(
        isAccepted: true,
        isLocked: true,
        lockStatus: PaymentLockStatus.locked,
        officialSupportEmail: 'support@meeemsl.com',
      ),
    );

    int callCount = 0;
    when(() => mockGetPaymentChangeRequest()).thenAnswer((_) async {
      callCount++;
      return Right(callCount == 1 ? unlockedOverview : relockedOverview);
    });

    when(() => mockUpdatePayoutInfo(any())).thenAnswer(
      (_) async => const Right(tPayout),
    );

    await tester.pumpWidget(const GetMaterialApp(home: PayoutInfoView()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Temporarily Unlocked for One-Time Update'), findsOneWidget);
    expect(
      find.text('Unlocked for one-time update. Saving your changes will automatically lock your payment details again.'),
      findsOneWidget,
    );
    expect(find.text('Save Payout Details'), findsOneWidget);

    await tester.tap(find.text('Save Payout Details'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));

    verify(() => mockUpdatePayoutInfo(any())).called(1);
    expect(profileController.paymentLock.value?.lockStatus, PaymentLockStatus.locked);
  });

  testWidgets('NotificationsView renders payment notifications and marks all read', (tester) async {
    final mockGetNotifs = MockGetNotificationsUseCase();
    final mockMarkRead = MockMarkNotificationReadUseCase();

    when(() => mockGetNotifs(limit: 30)).thenAnswer(
      (_) async => Right(
        NotificationInboxEntity(
          unreadCount: 1,
          notifications: [
            NotificationEntity(
              id: 'n1',
              title: 'Payment Info Change Approved',
              message: 'Your payout settings are unlocked for 48 hours.',
              type: NotificationType.payment,
              rawType: 'PAYMENT_CHANGE_APPROVED',
              timestamp: DateTime(2026, 12, 2, 10, 0),
              isRead: false,
            ),
          ],
        ),
      ),
    );
    when(() => mockMarkRead(markAll: true)).thenAnswer((_) async => const Right(0));

    final notifCtrl = NotificationsController(
      getNotificationsUseCase: mockGetNotifs,
      markNotificationReadUseCase: mockMarkRead,
    );
    Get.put<NotificationsController>(notifCtrl);

    await tester.pumpWidget(const GetMaterialApp(home: NotificationsView()));
    await tester.pumpAndSettle();

    expect(find.text('Payment Info Change Approved'), findsOneWidget);
    expect(find.text('Open Payout Settings →'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.done_all_rounded));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    verify(() => mockMarkRead(markAll: true)).called(1);
    expect(notifCtrl.unreadCount.value, 0);
    expect(notifCtrl.notifications.first.isRead, isTrue);
  });

  test('NotificationService detects PAYMENT_CHANGE_APPROVED and refreshes payment lock', () {
    bool callbackFired = false;
    NotificationService.onPaymentChangeNotification = (data) {
      callbackFired = data['requestId'] == 'cm_req_123';
    };

    clearInteractions(mockGetPaymentChangeRequest);
    when(() => mockGetPaymentChangeRequest()).thenAnswer(
      (_) async => const Right(
        PaymentChangeRequestOverviewEntity(
          paymentLock: PaymentLockEntity(
            isAccepted: true,
            isLocked: false,
            lockStatus: PaymentLockStatus.unlocked,
          ),
        ),
      ),
    );

    final service = NotificationService();
    service.handleFcmPayload({
      'type': 'PAYMENT_CHANGE_APPROVED',
      'screen': 'settings_payment',
      'requestId': 'cm_req_123',
      'partnerType': 'RIDER',
    });

    expect(callbackFired, isTrue);
    verify(() => mockGetPaymentChangeRequest()).called(1);
  });
}
