import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';
import '../../entities/rider_delivery_stats_entity.dart';
import '../../repositories/earnings_repository.dart';

class GetDeliveryStatsUseCase {
  final EarningsRepository repository;

  GetDeliveryStatsUseCase(this.repository);

  Future<Either<Failure, RiderDeliveryStatsBundleEntity>> call({
    String period = 'week',
    String? startDate,
    String? endDate,
    bool includeBreakdown = true,
  }) {
    return repository.getDeliveryStats(
      period: period,
      startDate: startDate,
      endDate: endDate,
      includeBreakdown: includeBreakdown,
    );
  }
}
