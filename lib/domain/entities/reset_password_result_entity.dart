import 'package:equatable/equatable.dart';

class SendResetOtpResultEntity extends Equatable {
  final String identity;
  final String identityType; // EMAIL or PHONE
  final String maskedDestination;
  final String? email;
  final String? phone;
  final String message;
  final int expiresIn;
  final int resendCooldown;

  const SendResetOtpResultEntity({
    required this.identity,
    required this.identityType,
    required this.maskedDestination,
    this.email,
    this.phone,
    this.message = '',
    this.expiresIn = 600,
    this.resendCooldown = 60,
  });

  @override
  List<Object?> get props => [
        identity,
        identityType,
        maskedDestination,
        email,
        phone,
        message,
        expiresIn,
        resendCooldown,
      ];
}
