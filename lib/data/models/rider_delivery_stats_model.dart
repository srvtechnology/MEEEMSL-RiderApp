import '../../domain/entities/rider_delivery_stats_entity.dart';

double _parseStatsDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

int _parseStatsInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

DateTime? _parseStatsDate(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  if (s.isEmpty) return null;
  return DateTime.tryParse(s);
}

class DeliveryBucketStatsModel extends DeliveryBucketStatsEntity {
  const DeliveryBucketStatsModel({
    super.label,
    super.period,
    super.deliveredCount,
    super.inProgressCount,
    super.offeredCount,
    super.cancelledCount,
    super.totalAssignedCount,
    super.earnings,
    super.prepaidEarnings,
    super.codEarnings,
    super.startDate,
    super.endDate,
  });

  factory DeliveryBucketStatsModel.fromJson(Map<String, dynamic> json) {
    return DeliveryBucketStatsModel(
      label: json['label']?.toString() ?? '',
      period: json['period']?.toString() ?? '',
      deliveredCount: _parseStatsInt(json['deliveredCount']),
      inProgressCount: _parseStatsInt(json['inProgressCount']),
      offeredCount: _parseStatsInt(json['offeredCount']),
      cancelledCount: _parseStatsInt(json['cancelledCount']),
      totalAssignedCount: _parseStatsInt(json['totalAssignedCount']),
      earnings: _parseStatsDouble(json['earnings']),
      prepaidEarnings: _parseStatsDouble(json['prepaidEarnings']),
      codEarnings: _parseStatsDouble(json['codEarnings']),
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
    );
  }

  factory DeliveryBucketStatsModel.fromEntity(DeliveryBucketStatsEntity entity) {
    return DeliveryBucketStatsModel(
      label: entity.label,
      period: entity.period,
      deliveredCount: entity.deliveredCount,
      inProgressCount: entity.inProgressCount,
      offeredCount: entity.offeredCount,
      cancelledCount: entity.cancelledCount,
      totalAssignedCount: entity.totalAssignedCount,
      earnings: entity.earnings,
      prepaidEarnings: entity.prepaidEarnings,
      codEarnings: entity.codEarnings,
      startDate: entity.startDate,
      endDate: entity.endDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'period': period,
      'deliveredCount': deliveredCount,
      'inProgressCount': inProgressCount,
      'offeredCount': offeredCount,
      'cancelledCount': cancelledCount,
      'totalAssignedCount': totalAssignedCount,
      'earnings': earnings,
      'prepaidEarnings': prepaidEarnings,
      'codEarnings': codEarnings,
      'startDate': startDate,
      'endDate': endDate,
    };
  }
}

class DailyBreakdownPointModel extends DailyBreakdownPointEntity {
  const DailyBreakdownPointModel({
    super.date,
    super.label,
    super.deliveredCount,
    super.inProgressCount,
    super.offeredCount,
    super.cancelledCount,
    super.earnings,
  });

  factory DailyBreakdownPointModel.fromJson(Map<String, dynamic> json) {
    return DailyBreakdownPointModel(
      date: json['date']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      deliveredCount: _parseStatsInt(json['deliveredCount']),
      inProgressCount: _parseStatsInt(json['inProgressCount']),
      offeredCount: _parseStatsInt(json['offeredCount']),
      cancelledCount: _parseStatsInt(json['cancelledCount']),
      earnings: _parseStatsDouble(json['earnings']),
    );
  }

  factory DailyBreakdownPointModel.fromEntity(DailyBreakdownPointEntity entity) {
    return DailyBreakdownPointModel(
      date: entity.date,
      label: entity.label,
      deliveredCount: entity.deliveredCount,
      inProgressCount: entity.inProgressCount,
      offeredCount: entity.offeredCount,
      cancelledCount: entity.cancelledCount,
      earnings: entity.earnings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'label': label,
      'deliveredCount': deliveredCount,
      'inProgressCount': inProgressCount,
      'offeredCount': offeredCount,
      'cancelledCount': cancelledCount,
      'earnings': earnings,
    };
  }
}

class DeliveryStatsFiltersModel extends DeliveryStatsFiltersEntity {
  const DeliveryStatsFiltersModel({
    super.period,
    super.startDate,
    super.endDate,
    super.isCustom,
    super.search,
  });

  factory DeliveryStatsFiltersModel.fromJson(Map<String, dynamic> json) {
    return DeliveryStatsFiltersModel(
      period: json['period']?.toString() ?? 'week',
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
      isCustom: json['isCustom'] == true,
      search: json['search']?.toString() ?? '',
    );
  }

  factory DeliveryStatsFiltersModel.fromEntity(DeliveryStatsFiltersEntity entity) {
    return DeliveryStatsFiltersModel(
      period: entity.period,
      startDate: entity.startDate,
      endDate: entity.endDate,
      isCustom: entity.isCustom,
      search: entity.search,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'period': period,
      'startDate': startDate,
      'endDate': endDate,
      'isCustom': isCustom,
      if (search.isNotEmpty) 'search': search,
    };
  }
}

class RiderDeliveryStatsBundleModel extends RiderDeliveryStatsBundleEntity {
  const RiderDeliveryStatsBundleModel({
    super.daily,
    super.weekly,
    super.thisWeek,
    super.monthly,
    super.last30Days,
    super.allTime,
    super.custom,
    super.selectedRange,
    super.dailyBreakdown,
    super.filters,
    super.currency,
    super.generatedAt,
  });

  /// Parses BOTH:
  /// 1) `GET /mobileapi/rider/delivery-stats` `data` object (where buckets are under `summary`)
  /// 2) Embedded `deliveryStats` object inside `/settings`, `/revenue`, `/orders`
  factory RiderDeliveryStatsBundleModel.fromJson(
    Map<String, dynamic> json, {
    List<dynamic>? externalDailyBreakdown,
    Map<String, dynamic>? externalFilters,
    String? fallbackCurrency,
  }) {
    final summary = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : json;

    DeliveryBucketStatsModel parseBucket(
      String key,
      String defaultLabel,
      String defaultPeriod,
    ) {
      final raw = summary[key];
      if (raw is Map) {
        return DeliveryBucketStatsModel.fromJson(Map<String, dynamic>.from(raw));
      }
      return DeliveryBucketStatsModel(label: defaultLabel, period: defaultPeriod);
    }

    final customRaw = summary['custom'];
    final customBucket = customRaw is Map
        ? DeliveryBucketStatsModel.fromJson(Map<String, dynamic>.from(customRaw))
        : null;

    final selectedRaw = json['selectedRange'] ?? summary['selectedRange'];
    final weeklyBucket = parseBucket('weekly', 'Weekly (Last 7 Days)', 'week');
    final selectedBucket = selectedRaw is Map
        ? DeliveryBucketStatsModel.fromJson(Map<String, dynamic>.from(selectedRaw))
        : (customBucket ?? weeklyBucket);

    final rawBreakdownList = (json['dailyBreakdown'] is List)
        ? json['dailyBreakdown'] as List
        : (externalDailyBreakdown ?? const <dynamic>[]);

    final breakdown = rawBreakdownList
        .whereType<Map>()
        .map((e) => DailyBreakdownPointModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final filtersRaw = json['filters'] is Map
        ? Map<String, dynamic>.from(json['filters'] as Map)
        : externalFilters;
    final filters = filtersRaw != null
        ? DeliveryStatsFiltersModel.fromJson(filtersRaw)
        : null;

    return RiderDeliveryStatsBundleModel(
      daily: parseBucket('daily', 'Daily (Today)', 'today'),
      weekly: weeklyBucket,
      thisWeek: parseBucket('thisWeek', 'This Week (Mon-Today)', 'this_week'),
      monthly: parseBucket('monthly', 'Monthly (This Month)', 'month'),
      last30Days: parseBucket('last30Days', 'Last 30 Days', 'last_30_days'),
      allTime: parseBucket('allTime', 'All Time', 'all'),
      custom: customBucket,
      selectedRange: selectedBucket,
      dailyBreakdown: breakdown,
      filters: filters,
      currency: json['currency']?.toString() ?? fallbackCurrency ?? 'NLe',
      generatedAt: _parseStatsDate(json['generatedAt']),
    );
  }

  factory RiderDeliveryStatsBundleModel.fromEntity(
    RiderDeliveryStatsBundleEntity entity,
  ) {
    return RiderDeliveryStatsBundleModel(
      daily: entity.daily,
      weekly: entity.weekly,
      thisWeek: entity.thisWeek,
      monthly: entity.monthly,
      last30Days: entity.last30Days,
      allTime: entity.allTime,
      custom: entity.custom,
      selectedRange: entity.selectedRange,
      dailyBreakdown: entity.dailyBreakdown,
      filters: entity.filters,
      currency: entity.currency,
      generatedAt: entity.generatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'summary': {
        'daily': DeliveryBucketStatsModel.fromEntity(daily).toJson(),
        'weekly': DeliveryBucketStatsModel.fromEntity(weekly).toJson(),
        'thisWeek': DeliveryBucketStatsModel.fromEntity(thisWeek).toJson(),
        'monthly': DeliveryBucketStatsModel.fromEntity(monthly).toJson(),
        'last30Days': DeliveryBucketStatsModel.fromEntity(last30Days).toJson(),
        'allTime': DeliveryBucketStatsModel.fromEntity(allTime).toJson(),
        'custom': custom != null
            ? DeliveryBucketStatsModel.fromEntity(custom!).toJson()
            : null,
      },
      'selectedRange': DeliveryBucketStatsModel.fromEntity(selectedRange).toJson(),
      'dailyBreakdown': dailyBreakdown
          .map((e) => DailyBreakdownPointModel.fromEntity(e).toJson())
          .toList(),
      if (filters != null)
        'filters': DeliveryStatsFiltersModel.fromEntity(filters!).toJson(),
      'currency': currency,
      if (generatedAt != null) 'generatedAt': generatedAt!.toIso8601String(),
    };
  }
}

class RiderOrderCountsModel extends RiderOrderCountsEntity {
  const RiderOrderCountsModel({
    super.all,
    super.active,
    super.offered,
    super.completed,
    super.cancelled,
  });

  factory RiderOrderCountsModel.fromJson(Map<String, dynamic> json) {
    return RiderOrderCountsModel(
      all: _parseStatsInt(json['all']),
      active: _parseStatsInt(json['active']),
      offered: _parseStatsInt(json['offered']),
      completed: _parseStatsInt(json['completed']),
      cancelled: _parseStatsInt(json['cancelled']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'all': all,
      'active': active,
      'offered': offered,
      'completed': completed,
      'cancelled': cancelled,
    };
  }
}
