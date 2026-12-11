import 'package:dartz/dartz.dart';
import '../../../core/error/failures.dart';
import '../../entities/rider_delivery_stats_entity.dart';
import '../../repositories/order_repository.dart';

class GetOrdersWithStatsUseCase {
  final OrderRepository repository;

  GetOrdersWithStatsUseCase(this.repository);

  Future<Either<Failure, RiderOrdersPageResultEntity>> call({
    String? statusFilter,
    String? period,
    String? startDate,
    String? endDate,
    String? search,
  }) {
    return repository.getOrdersWithStats(
      statusFilter: statusFilter,
      period: period,
      startDate: startDate,
      endDate: endDate,
      search: search,
    );
  }
}
