import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';
import '../../entities/payment_lock_entity.dart';
import '../../repositories/profile_repository.dart';

class SubmitPaymentChangeRequestUseCase {
  final ProfileRepository repository;

  SubmitPaymentChangeRequestUseCase(this.repository);

  Future<Either<Failure, SubmitPaymentChangeRequestResultEntity>> call({
    required String reason,
    String? requesterEmail,
  }) {
    return repository.submitPaymentChangeRequest(
      reason: reason,
      requesterEmail: requesterEmail,
    );
  }
}
