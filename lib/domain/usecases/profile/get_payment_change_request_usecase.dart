import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';
import '../../entities/payment_lock_entity.dart';
import '../../repositories/profile_repository.dart';

class GetPaymentChangeRequestUseCase {
  final ProfileRepository repository;

  GetPaymentChangeRequestUseCase(this.repository);

  Future<Either<Failure, PaymentChangeRequestOverviewEntity>> call() {
    return repository.getPaymentChangeRequest();
  }
}
