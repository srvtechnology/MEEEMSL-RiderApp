import 'package:dartz/dartz.dart';
import '../../core/error/failures.dart';
import '../entities/order_entity.dart';
import '../entities/rider_delivery_stats_entity.dart';

abstract class OrderRepository {
  Future<Either<Failure, List<OrderEntity>>> getActiveOrders();
  Future<Either<Failure, OrderEntity?>> getIncomingOrder();
  Future<Either<Failure, OrderEntity>> acceptOrder(String orderId, {OrderEntity? cachedOrder});
  Future<Either<Failure, bool>> declineOrder(String orderId, String reason);
  Future<Either<Failure, OrderEntity>> updateOrderStatus(
    String orderId,
    OrderStatus status, {
    String? proofPhotoUrl,
    String? customerOtp,
    String? cancellationReason,
    List<String>? pickupPhotos,
  });
  Future<Either<Failure, OrderEntity>> cancelTrip(String orderId, String cancellationReason);
  Future<Either<Failure, List<OrderEntity>>> getOrderHistory({
    String? statusFilter,
    String? period,
    String? startDate,
    String? endDate,
    String? search,
  });
  Future<Either<Failure, RiderOrdersPageResultEntity>> getOrdersWithStats({
    String? statusFilter,
    String? period,
    String? startDate,
    String? endDate,
    String? search,
  });
  Future<Either<Failure, OrderEntity>> getOrderDetails(String orderId);
}
