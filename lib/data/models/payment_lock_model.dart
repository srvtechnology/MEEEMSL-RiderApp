import '../../domain/entities/payment_lock_entity.dart';
import 'payout_info_model.dart';

DateTime? _parseIsoDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim());
  }
  return null;
}

class PendingPaymentChangeRequestModel extends PendingPaymentChangeRequestEntity {
  const PendingPaymentChangeRequestModel({
    required super.id,
    required super.reason,
    super.createdAt,
  });

  factory PendingPaymentChangeRequestModel.fromJson(Map<String, dynamic> json) {
    return PendingPaymentChangeRequestModel(
      id: json['id']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      createdAt: _parseIsoDate(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reason': reason,
      'createdAt': createdAt?.toUtc().toIso8601String(),
    };
  }

  factory PendingPaymentChangeRequestModel.fromEntity(
    PendingPaymentChangeRequestEntity entity,
  ) {
    return PendingPaymentChangeRequestModel(
      id: entity.id,
      reason: entity.reason,
      createdAt: entity.createdAt,
    );
  }
}

class RejectedPaymentChangeRequestModel extends RejectedPaymentChangeRequestEntity {
  const RejectedPaymentChangeRequestModel({
    required super.id,
    super.adminNote,
    super.reviewedAt,
  });

  factory RejectedPaymentChangeRequestModel.fromJson(Map<String, dynamic> json) {
    return RejectedPaymentChangeRequestModel(
      id: json['id']?.toString() ?? '',
      adminNote: json['adminNote']?.toString(),
      reviewedAt: _parseIsoDate(json['reviewedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'adminNote': adminNote,
      'reviewedAt': reviewedAt?.toUtc().toIso8601String(),
    };
  }

  factory RejectedPaymentChangeRequestModel.fromEntity(
    RejectedPaymentChangeRequestEntity entity,
  ) {
    return RejectedPaymentChangeRequestModel(
      id: entity.id,
      adminNote: entity.adminNote,
      reviewedAt: entity.reviewedAt,
    );
  }
}

class PaymentLockModel extends PaymentLockEntity {
  const PaymentLockModel({
    super.isAccepted,
    super.isLocked,
    super.lockStatus,
    super.activeRequestId,
    super.unlockExpiresAt,
    super.pendingRequest,
    super.lastRejectedRequest,
    super.officialSupportEmail,
  });

  factory PaymentLockModel.fromJson(Map<String, dynamic> json) {
    final lockStatus = PaymentLockStatus.fromString(json['lockStatus']?.toString());
    final isLockedVal = json['isLocked'] is bool
        ? json['isLocked'] as bool
        : (lockStatus == PaymentLockStatus.locked ||
            lockStatus == PaymentLockStatus.pendingRequest);

    return PaymentLockModel(
      isAccepted: json['isAccepted'] as bool? ?? false,
      isLocked: isLockedVal,
      lockStatus: lockStatus,
      activeRequestId: json['activeRequestId']?.toString(),
      unlockExpiresAt: _parseIsoDate(json['unlockExpiresAt']),
      pendingRequest: json['pendingRequest'] is Map<String, dynamic>
          ? PendingPaymentChangeRequestModel.fromJson(
              json['pendingRequest'] as Map<String, dynamic>,
            )
          : null,
      lastRejectedRequest: json['lastRejectedRequest'] is Map<String, dynamic>
          ? RejectedPaymentChangeRequestModel.fromJson(
              json['lastRejectedRequest'] as Map<String, dynamic>,
            )
          : null,
      officialSupportEmail:
          (json['officialSupportEmail']?.toString().trim().isNotEmpty == true)
              ? json['officialSupportEmail'].toString().trim()
              : 'support@meeemsl.com',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isAccepted': isAccepted,
      'isLocked': isLocked,
      'lockStatus': lockStatus.apiValue,
      'activeRequestId': activeRequestId,
      'unlockExpiresAt': unlockExpiresAt?.toUtc().toIso8601String(),
      'pendingRequest': pendingRequest != null
          ? PendingPaymentChangeRequestModel.fromEntity(pendingRequest!).toJson()
          : null,
      'lastRejectedRequest': lastRejectedRequest != null
          ? RejectedPaymentChangeRequestModel.fromEntity(lastRejectedRequest!).toJson()
          : null,
      'officialSupportEmail': officialSupportEmail,
    };
  }

  factory PaymentLockModel.fromEntity(PaymentLockEntity entity) {
    return PaymentLockModel(
      isAccepted: entity.isAccepted,
      isLocked: entity.isLocked,
      lockStatus: entity.lockStatus,
      activeRequestId: entity.activeRequestId,
      unlockExpiresAt: entity.unlockExpiresAt,
      pendingRequest: entity.pendingRequest,
      lastRejectedRequest: entity.lastRejectedRequest,
      officialSupportEmail: entity.officialSupportEmail,
    );
  }
}

class PaymentChangeRequestModel extends PaymentChangeRequestEntity {
  const PaymentChangeRequestModel({
    required super.id,
    super.userId,
    super.partnerType,
    super.partnerId,
    super.partnerName,
    super.status,
    super.reason,
    super.requesterEmail,
    super.requesterPhone,
    super.adminNote,
    super.reviewedAt,
    super.unlockExpiresAt,
    super.completedAt,
    super.createdAt,
    super.updatedAt,
  });

  factory PaymentChangeRequestModel.fromJson(Map<String, dynamic> json) {
    return PaymentChangeRequestModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString(),
      partnerType: json['partnerType']?.toString(),
      partnerId: json['partnerId']?.toString(),
      partnerName: json['partnerName']?.toString(),
      status: PaymentChangeRequestStatus.fromString(json['status']?.toString()),
      reason: json['reason']?.toString() ?? '',
      requesterEmail: json['requesterEmail']?.toString(),
      requesterPhone: json['requesterPhone']?.toString(),
      adminNote: json['adminNote']?.toString(),
      reviewedAt: _parseIsoDate(json['reviewedAt']),
      unlockExpiresAt: _parseIsoDate(json['unlockExpiresAt']),
      completedAt: _parseIsoDate(json['completedAt']),
      createdAt: _parseIsoDate(json['createdAt']),
      updatedAt: _parseIsoDate(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'partnerType': partnerType,
      'partnerId': partnerId,
      'partnerName': partnerName,
      'status': status.apiValue,
      'reason': reason,
      'requesterEmail': requesterEmail,
      'requesterPhone': requesterPhone,
      'adminNote': adminNote,
      'reviewedAt': reviewedAt?.toUtc().toIso8601String(),
      'unlockExpiresAt': unlockExpiresAt?.toUtc().toIso8601String(),
      'completedAt': completedAt?.toUtc().toIso8601String(),
      'createdAt': createdAt?.toUtc().toIso8601String(),
      'updatedAt': updatedAt?.toUtc().toIso8601String(),
    };
  }
}

class PaymentChangeRequestOverviewModel extends PaymentChangeRequestOverviewEntity {
  const PaymentChangeRequestOverviewModel({
    super.partnerType,
    super.partnerId,
    super.partnerName,
    super.currentPayment,
    super.paymentLock,
    super.recentRequests,
  });

  factory PaymentChangeRequestOverviewModel.fromJson(Map<String, dynamic> json) {
    final currentPaymentJson = json['currentPayment'];
    final paymentLockJson = json['paymentLock'];
    final recentJson = json['recentRequests'];

    return PaymentChangeRequestOverviewModel(
      partnerType: json['partnerType']?.toString() ?? 'RIDER',
      partnerId: json['partnerId']?.toString() ?? '',
      partnerName: json['partnerName']?.toString() ?? '',
      currentPayment: currentPaymentJson is Map<String, dynamic>
          ? PayoutInfoModel.fromJson(currentPaymentJson)
          : null,
      paymentLock: paymentLockJson is Map<String, dynamic>
          ? PaymentLockModel.fromJson(paymentLockJson)
          : const PaymentLockModel(),
      recentRequests: recentJson is List
          ? recentJson
              .whereType<Map<String, dynamic>>()
              .map(PaymentChangeRequestModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class SubmitPaymentChangeRequestResultModel
    extends SubmitPaymentChangeRequestResultEntity {
  const SubmitPaymentChangeRequestResultModel({
    required super.message,
    required super.request,
    required super.paymentLock,
  });

  factory SubmitPaymentChangeRequestResultModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final requestJson = data['request'] is Map<String, dynamic>
        ? data['request'] as Map<String, dynamic>
        : <String, dynamic>{};
    final lockJson = data['paymentLock'] is Map<String, dynamic>
        ? data['paymentLock'] as Map<String, dynamic>
        : <String, dynamic>{};

    return SubmitPaymentChangeRequestResultModel(
      message: json['message']?.toString() ??
          'Official payment change request submitted.',
      request: PaymentChangeRequestModel.fromJson(requestJson),
      paymentLock: PaymentLockModel.fromJson(lockJson),
    );
  }
}
