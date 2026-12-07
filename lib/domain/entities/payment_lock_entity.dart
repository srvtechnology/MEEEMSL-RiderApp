import 'package:equatable/equatable.dart';
import 'payout_info_entity.dart';

enum PaymentLockStatus {
  editable,
  locked,
  pendingRequest,
  unlocked;

  String get apiValue {
    switch (this) {
      case PaymentLockStatus.editable:
        return 'EDITABLE';
      case PaymentLockStatus.locked:
        return 'LOCKED';
      case PaymentLockStatus.pendingRequest:
        return 'PENDING_REQUEST';
      case PaymentLockStatus.unlocked:
        return 'UNLOCKED';
    }
  }

  static PaymentLockStatus fromString(String? value) {
    switch (value?.trim().toUpperCase()) {
      case 'LOCKED':
        return PaymentLockStatus.locked;
      case 'PENDING_REQUEST':
        return PaymentLockStatus.pendingRequest;
      case 'UNLOCKED':
        return PaymentLockStatus.unlocked;
      case 'EDITABLE':
      default:
        return PaymentLockStatus.editable;
    }
  }
}

enum PaymentChangeRequestStatus {
  pending,
  approved,
  rejected,
  completed,
  expired;

  String get apiValue {
    switch (this) {
      case PaymentChangeRequestStatus.pending:
        return 'PENDING';
      case PaymentChangeRequestStatus.approved:
        return 'APPROVED';
      case PaymentChangeRequestStatus.rejected:
        return 'REJECTED';
      case PaymentChangeRequestStatus.completed:
        return 'COMPLETED';
      case PaymentChangeRequestStatus.expired:
        return 'EXPIRED';
    }
  }

  String get displayLabel {
    switch (this) {
      case PaymentChangeRequestStatus.pending:
        return 'Pending';
      case PaymentChangeRequestStatus.approved:
        return 'Approved';
      case PaymentChangeRequestStatus.rejected:
        return 'Rejected';
      case PaymentChangeRequestStatus.completed:
        return 'Completed';
      case PaymentChangeRequestStatus.expired:
        return 'Expired';
    }
  }

  static PaymentChangeRequestStatus fromString(String? value) {
    switch (value?.trim().toUpperCase()) {
      case 'APPROVED':
        return PaymentChangeRequestStatus.approved;
      case 'REJECTED':
        return PaymentChangeRequestStatus.rejected;
      case 'COMPLETED':
        return PaymentChangeRequestStatus.completed;
      case 'EXPIRED':
        return PaymentChangeRequestStatus.expired;
      case 'PENDING':
      default:
        return PaymentChangeRequestStatus.pending;
    }
  }
}

class PendingPaymentChangeRequestEntity extends Equatable {
  final String id;
  final String reason;
  final DateTime? createdAt;

  const PendingPaymentChangeRequestEntity({
    required this.id,
    required this.reason,
    this.createdAt,
  });

  @override
  List<Object?> get props => [id, reason, createdAt];
}

class RejectedPaymentChangeRequestEntity extends Equatable {
  final String id;
  final String? adminNote;
  final DateTime? reviewedAt;

  const RejectedPaymentChangeRequestEntity({
    required this.id,
    this.adminNote,
    this.reviewedAt,
  });

  @override
  List<Object?> get props => [id, adminNote, reviewedAt];
}

class PaymentLockEntity extends Equatable {
  final bool isAccepted;
  final bool isLocked;
  final PaymentLockStatus lockStatus;
  final String? activeRequestId;
  final DateTime? unlockExpiresAt;
  final PendingPaymentChangeRequestEntity? pendingRequest;
  final RejectedPaymentChangeRequestEntity? lastRejectedRequest;
  final String officialSupportEmail;

  const PaymentLockEntity({
    this.isAccepted = false,
    this.isLocked = false,
    this.lockStatus = PaymentLockStatus.editable,
    this.activeRequestId,
    this.unlockExpiresAt,
    this.pendingRequest,
    this.lastRejectedRequest,
    this.officialSupportEmail = 'support@meeemsl.com',
  });

  bool get isEditable => !isLocked;
  bool get isPendingRequest => lockStatus == PaymentLockStatus.pendingRequest;
  bool get isUnlocked => lockStatus == PaymentLockStatus.unlocked;

  PaymentLockEntity copyWith({
    bool? isAccepted,
    bool? isLocked,
    PaymentLockStatus? lockStatus,
    String? activeRequestId,
    DateTime? unlockExpiresAt,
    PendingPaymentChangeRequestEntity? pendingRequest,
    RejectedPaymentChangeRequestEntity? lastRejectedRequest,
    String? officialSupportEmail,
  }) {
    return PaymentLockEntity(
      isAccepted: isAccepted ?? this.isAccepted,
      isLocked: isLocked ?? this.isLocked,
      lockStatus: lockStatus ?? this.lockStatus,
      activeRequestId: activeRequestId ?? this.activeRequestId,
      unlockExpiresAt: unlockExpiresAt ?? this.unlockExpiresAt,
      pendingRequest: pendingRequest ?? this.pendingRequest,
      lastRejectedRequest: lastRejectedRequest ?? this.lastRejectedRequest,
      officialSupportEmail: officialSupportEmail ?? this.officialSupportEmail,
    );
  }

  @override
  List<Object?> get props => [
        isAccepted,
        isLocked,
        lockStatus,
        activeRequestId,
        unlockExpiresAt,
        pendingRequest,
        lastRejectedRequest,
        officialSupportEmail,
      ];
}

class PaymentChangeRequestEntity extends Equatable {
  final String id;
  final String? userId;
  final String? partnerType;
  final String? partnerId;
  final String? partnerName;
  final PaymentChangeRequestStatus status;
  final String reason;
  final String? requesterEmail;
  final String? requesterPhone;
  final String? adminNote;
  final DateTime? reviewedAt;
  final DateTime? unlockExpiresAt;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PaymentChangeRequestEntity({
    required this.id,
    this.userId,
    this.partnerType,
    this.partnerId,
    this.partnerName,
    this.status = PaymentChangeRequestStatus.pending,
    this.reason = '',
    this.requesterEmail,
    this.requesterPhone,
    this.adminNote,
    this.reviewedAt,
    this.unlockExpiresAt,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        partnerType,
        partnerId,
        partnerName,
        status,
        reason,
        requesterEmail,
        requesterPhone,
        adminNote,
        reviewedAt,
        unlockExpiresAt,
        completedAt,
        createdAt,
        updatedAt,
      ];
}

class PaymentChangeRequestOverviewEntity extends Equatable {
  final String partnerType;
  final String partnerId;
  final String partnerName;
  final PayoutInfoEntity? currentPayment;
  final PaymentLockEntity paymentLock;
  final List<PaymentChangeRequestEntity> recentRequests;

  const PaymentChangeRequestOverviewEntity({
    this.partnerType = 'RIDER',
    this.partnerId = '',
    this.partnerName = '',
    this.currentPayment,
    this.paymentLock = const PaymentLockEntity(),
    this.recentRequests = const [],
  });

  @override
  List<Object?> get props => [
        partnerType,
        partnerId,
        partnerName,
        currentPayment,
        paymentLock,
        recentRequests,
      ];
}

class SubmitPaymentChangeRequestResultEntity extends Equatable {
  final String message;
  final PaymentChangeRequestEntity request;
  final PaymentLockEntity paymentLock;

  const SubmitPaymentChangeRequestResultEntity({
    required this.message,
    required this.request,
    required this.paymentLock,
  });

  @override
  List<Object?> get props => [message, request, paymentLock];
}
