import 'package:flutter_test/flutter_test.dart';
import 'package:meeem_rider/data/models/notification_model.dart';
import 'package:meeem_rider/data/models/payment_lock_model.dart';
import 'package:meeem_rider/data/models/rider_model.dart';
import 'package:meeem_rider/data/models/rider_settings_model.dart';
import 'package:meeem_rider/domain/entities/notification_entity.dart';
import 'package:meeem_rider/domain/entities/payment_lock_entity.dart';
import 'package:meeem_rider/domain/entities/payout_info_entity.dart';

void main() {
  group('PaymentLockModel & PaymentChangeRequest Models', () {
    test('parses GET /mobileapi/partner/payment-change-request payload', () {
      final json = {
        'partnerType': 'RIDER',
        'partnerId': 'cm_rider_123',
        'partnerName': 'Mohamed Kamara',
        'currentPayment': {
          'paymentOption': 'Orange Money',
          'preferredPayoutMethod': 'Mobile Wallet',
          'mobileMoneyOption': 'Orange Money',
          'mobileNumber': '+23276123456',
          'agentNumber': '884421',
          'bankName': null,
          'bankAddress': null,
          'accountHolderName': null,
          'accountNumber': null,
          'bbanNumber': null,
          'branchName': null,
        },
        'paymentLock': {
          'isAccepted': true,
          'isLocked': true,
          'lockStatus': 'LOCKED',
          'activeRequestId': null,
          'unlockExpiresAt': null,
          'pendingRequest': null,
          'lastRejectedRequest': {
            'id': 'cm_req_old',
            'adminNote': 'Please include your new registered Africell number in reason.',
            'reviewedAt': '2026-12-01T14:20:00.000Z',
          },
          'officialSupportEmail': 'support@meeemsl.com',
        },
        'recentRequests': [
          {
            'id': 'cm_req_old',
            'status': 'REJECTED',
            'reason': 'Change my number',
            'requesterEmail': 'rider@example.com',
            'adminNote': 'Please include your new registered Africell number in reason.',
            'reviewedAt': '2026-12-01T14:20:00.000Z',
            'unlockExpiresAt': null,
            'completedAt': null,
            'createdAt': '2026-12-01T10:00:00.000Z',
          },
        ],
      };

      final overview = PaymentChangeRequestOverviewModel.fromJson(json);

      expect(overview.partnerType, 'RIDER');
      expect(overview.partnerId, 'cm_rider_123');
      expect(overview.partnerName, 'Mohamed Kamara');
      expect(overview.currentPayment?.paymentOption, PaymentOption.orangeMoney);
      expect(overview.currentPayment?.mobileNumber, '+23276123456');
      expect(overview.currentPayment?.agentNumber, '884421');

      expect(overview.paymentLock.isAccepted, isTrue);
      expect(overview.paymentLock.isLocked, isTrue);
      expect(overview.paymentLock.lockStatus, PaymentLockStatus.locked);
      expect(overview.paymentLock.officialSupportEmail, 'support@meeemsl.com');
      expect(overview.paymentLock.lastRejectedRequest?.id, 'cm_req_old');
      expect(
        overview.paymentLock.lastRejectedRequest?.adminNote,
        'Please include your new registered Africell number in reason.',
      );

      expect(overview.recentRequests.length, 1);
      expect(overview.recentRequests.first.status, PaymentChangeRequestStatus.rejected);
    });

    test('parses POST /mobileapi/partner/payment-change-request payload', () {
      final json = {
        'success': true,
        'message': 'Official payment change request submitted.',
        'data': {
          'request': {
            'id': 'cm_req_new',
            'userId': 'cm_user_1',
            'partnerType': 'RIDER',
            'partnerId': 'cm_rider_1',
            'partnerName': 'Mohamed Kamara',
            'status': 'PENDING',
            'reason': 'Switching to +23278555111',
            'requesterEmail': 'partner@example.com',
            'createdAt': '2026-12-02T07:30:00.000Z',
            'updatedAt': '2026-12-02T07:30:00.000Z',
          },
          'paymentLock': {
            'isAccepted': true,
            'isLocked': true,
            'lockStatus': 'PENDING_REQUEST',
            'activeRequestId': null,
            'unlockExpiresAt': null,
            'pendingRequest': {
              'id': 'cm_req_new',
              'reason': 'Switching to +23278555111',
              'createdAt': '2026-12-02T07:30:00.000Z',
            },
            'lastRejectedRequest': null,
            'officialSupportEmail': 'support@meeemsl.com',
          },
        },
      };

      final result = SubmitPaymentChangeRequestResultModel.fromJson(json);

      expect(result.request.id, 'cm_req_new');
      expect(result.request.status, PaymentChangeRequestStatus.pending);
      expect(result.paymentLock.lockStatus, PaymentLockStatus.pendingRequest);
      expect(result.paymentLock.isLocked, isTrue);
      expect(result.paymentLock.pendingRequest?.reason, 'Switching to +23278555111');
    });

    test('parses UNLOCKED paymentLock in RiderSettingsModel and RiderModel', () {
      final lockJson = {
        'isAccepted': true,
        'isLocked': false,
        'lockStatus': 'UNLOCKED',
        'activeRequestId': 'cm_req_active',
        'unlockExpiresAt': '2026-12-09T12:00:00.000Z',
        'pendingRequest': null,
        'lastRejectedRequest': null,
        'officialSupportEmail': 'support@meeemsl.com',
      };

      final settings = RiderSettingsModel.fromJson({
        'rider': {'id': 'r1', 'status': 'APPROVED'},
        'paymentLock': lockJson,
      });

      expect(settings.paymentLock?.lockStatus, PaymentLockStatus.unlocked);
      expect(settings.paymentLock?.isLocked, isFalse);
      expect(settings.paymentLock?.activeRequestId, 'cm_req_active');
      expect(settings.paymentLock?.unlockExpiresAt, DateTime.parse('2026-12-09T12:00:00.000Z'));

      final rider = RiderModel.fromJson({
        'rider': {'id': 'r1', 'status': 'APPROVED'},
        'paymentLock': lockJson,
      });
      expect(rider.paymentLock?.lockStatus, PaymentLockStatus.unlocked);
    });
  });

  group('NotificationModel v1 API parsing', () {
    test('parses GET /mobileapi/v1/notifications response', () {
      final inbox = NotificationInboxModel.fromJson({
        'success': true,
        'data': {
          'notifications': [
            {
              'id': 'cm_notif_1',
              'userId': 'cm_user_1',
              'title': 'Payment Info Change Approved',
              'body': 'Your request to update your payment has been approved.',
              'type': 'PAYMENT_CHANGE_APPROVED',
              'link': '/rider/settings',
              'isRead': false,
              'readAt': null,
              'metadata': {
                'requestId': 'cm_req_123',
                'partnerType': 'RIDER',
                'status': 'APPROVED',
              },
              'createdAt': '2026-12-02T07:30:00.000Z',
            },
          ],
          'unread_count': 1,
        },
      });

      expect(inbox.unreadCount, 1);
      expect(inbox.notifications.length, 1);
      final n = inbox.notifications.first;
      expect(n.id, 'cm_notif_1');
      expect(n.type, NotificationType.payment);
      expect(n.isPaymentLockNotification, isTrue);
      expect(n.isRead, isFalse);
    });

    test('parses GET /mobileapi/v1/notifications/unread-count response', () {
      final count = NotificationUnreadCountModel.fromJson({
        'success': true,
        'data': {
          'unread_count': 3,
          'in_app_unread_count': 2,
          'has_critical': false,
        },
      });

      expect(count.unreadCount, 3);
      expect(count.inAppUnreadCount, 2);
      expect(count.hasCritical, isFalse);
    });
  });
}
