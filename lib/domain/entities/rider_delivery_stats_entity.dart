import 'package:equatable/equatable.dart';
import 'order_entity.dart';

/// Represents delivery counts & realized earnings for a single time bucket
/// (e.g. `daily`, `weekly`, `thisWeek`, `monthly`, `last30Days`, `allTime`, `custom`).
class DeliveryBucketStatsEntity extends Equatable {
  final String label;
  final String period;
  final int deliveredCount;
  final int inProgressCount;
  final int offeredCount;
  final int cancelledCount;
  final int totalAssignedCount;
  final double earnings;
  final double prepaidEarnings;
  final double codEarnings;
  final String? startDate;
  final String? endDate;

  const DeliveryBucketStatsEntity({
    this.label = '',
    this.period = '',
    this.deliveredCount = 0,
    this.inProgressCount = 0,
    this.offeredCount = 0,
    this.cancelledCount = 0,
    this.totalAssignedCount = 0,
    this.earnings = 0.0,
    this.prepaidEarnings = 0.0,
    this.codEarnings = 0.0,
    this.startDate,
    this.endDate,
  });

  @override
  List<Object?> get props => [
        label,
        period,
        deliveredCount,
        inProgressCount,
        offeredCount,
        cancelledCount,
        totalAssignedCount,
        earnings,
        prepaidEarnings,
        codEarnings,
        startDate,
        endDate,
      ];
}

/// Represents a single day bar/point in `dailyBreakdown`.
class DailyBreakdownPointEntity extends Equatable {
  final String date; // YYYY-MM-DD
  final String label; // e.g. "Dec 9"
  final int deliveredCount;
  final int inProgressCount;
  final int offeredCount;
  final int cancelledCount;
  final double earnings;

  const DailyBreakdownPointEntity({
    this.date = '',
    this.label = '',
    this.deliveredCount = 0,
    this.inProgressCount = 0,
    this.offeredCount = 0,
    this.cancelledCount = 0,
    this.earnings = 0.0,
  });

  @override
  List<Object?> get props => [
        date,
        label,
        deliveredCount,
        inProgressCount,
        offeredCount,
        cancelledCount,
        earnings,
      ];
}

/// Filter echo returned by `/delivery-stats`, `/revenue`, and `/orders`.
class DeliveryStatsFiltersEntity extends Equatable {
  final String period;
  final String? startDate;
  final String? endDate;
  final bool isCustom;
  final String search;

  const DeliveryStatsFiltersEntity({
    this.period = 'week',
    this.startDate,
    this.endDate,
    this.isCustom = false,
    this.search = '',
  });

  @override
  List<Object?> get props => [period, startDate, endDate, isCustom, search];
}

/// Unified container for rider delivery counts, earnings buckets, and daily breakdown
/// returned by `GET /mobileapi/rider/delivery-stats` as well as embedded inside
/// `/settings`, `/revenue`, and `/orders`.
class RiderDeliveryStatsBundleEntity extends Equatable {
  final DeliveryBucketStatsEntity daily;
  final DeliveryBucketStatsEntity weekly;
  final DeliveryBucketStatsEntity thisWeek;
  final DeliveryBucketStatsEntity monthly;
  final DeliveryBucketStatsEntity last30Days;
  final DeliveryBucketStatsEntity allTime;
  final DeliveryBucketStatsEntity? custom;
  final DeliveryBucketStatsEntity selectedRange;
  final List<DailyBreakdownPointEntity> dailyBreakdown;
  final DeliveryStatsFiltersEntity? filters;
  final String currency;
  final DateTime? generatedAt;

  const RiderDeliveryStatsBundleEntity({
    this.daily = const DeliveryBucketStatsEntity(label: 'Daily (Today)', period: 'today'),
    this.weekly = const DeliveryBucketStatsEntity(label: 'Weekly (Last 7 Days)', period: 'week'),
    this.thisWeek = const DeliveryBucketStatsEntity(label: 'This Week (Mon-Today)', period: 'this_week'),
    this.monthly = const DeliveryBucketStatsEntity(label: 'Monthly (This Month)', period: 'month'),
    this.last30Days = const DeliveryBucketStatsEntity(label: 'Last 30 Days', period: 'last_30_days'),
    this.allTime = const DeliveryBucketStatsEntity(label: 'All Time', period: 'all'),
    this.custom,
    this.selectedRange = const DeliveryBucketStatsEntity(),
    this.dailyBreakdown = const [],
    this.filters,
    this.currency = 'NLe',
    this.generatedAt,
  });

  RiderDeliveryStatsBundleEntity copyWith({
    DeliveryBucketStatsEntity? daily,
    DeliveryBucketStatsEntity? weekly,
    DeliveryBucketStatsEntity? thisWeek,
    DeliveryBucketStatsEntity? monthly,
    DeliveryBucketStatsEntity? last30Days,
    DeliveryBucketStatsEntity? allTime,
    DeliveryBucketStatsEntity? custom,
    DeliveryBucketStatsEntity? selectedRange,
    List<DailyBreakdownPointEntity>? dailyBreakdown,
    DeliveryStatsFiltersEntity? filters,
    String? currency,
    DateTime? generatedAt,
  }) {
    return RiderDeliveryStatsBundleEntity(
      daily: daily ?? this.daily,
      weekly: weekly ?? this.weekly,
      thisWeek: thisWeek ?? this.thisWeek,
      monthly: monthly ?? this.monthly,
      last30Days: last30Days ?? this.last30Days,
      allTime: allTime ?? this.allTime,
      custom: custom ?? this.custom,
      selectedRange: selectedRange ?? this.selectedRange,
      dailyBreakdown: dailyBreakdown ?? this.dailyBreakdown,
      filters: filters ?? this.filters,
      currency: currency ?? this.currency,
      generatedAt: generatedAt ?? this.generatedAt,
    );
  }

  @override
  List<Object?> get props => [
        daily,
        weekly,
        thisWeek,
        monthly,
        last30Days,
        allTime,
        custom,
        selectedRange,
        dailyBreakdown,
        filters,
        currency,
        generatedAt,
      ];
}

/// Tab counts returned by `GET /mobileapi/rider/orders`.
class RiderOrderCountsEntity extends Equatable {
  final int all;
  final int active;
  final int offered;
  final int completed;
  final int cancelled;

  const RiderOrderCountsEntity({
    this.all = 0,
    this.active = 0,
    this.offered = 0,
    this.completed = 0,
    this.cancelled = 0,
  });

  @override
  List<Object?> get props => [all, active, offered, completed, cancelled];
}

/// Enriched orders response from `GET /mobileapi/rider/orders`.
class RiderOrdersPageResultEntity extends Equatable {
  final List<OrderEntity> orders;
  final RiderOrderCountsEntity? counts;
  final DeliveryStatsFiltersEntity? filters;
  final RiderDeliveryStatsBundleEntity? deliveryStats;
  final List<DailyBreakdownPointEntity> dailyBreakdown;

  const RiderOrdersPageResultEntity({
    required this.orders,
    this.counts,
    this.filters,
    this.deliveryStats,
    this.dailyBreakdown = const [],
  });

  @override
  List<Object?> get props => [orders, counts, filters, deliveryStats, dailyBreakdown];
}
