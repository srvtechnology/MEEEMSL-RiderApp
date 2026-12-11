import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:meeem_rider/core/constants/api_endpoints.dart';
import 'package:meeem_rider/core/error/exceptions.dart';
import 'package:meeem_rider/core/network/dio_client.dart';
import 'package:meeem_rider/core/network/mock_interceptor.dart';
import 'package:meeem_rider/core/utils/formatters.dart';
import 'package:meeem_rider/data/datasources/earnings_remote_datasource.dart';
import 'package:meeem_rider/data/datasources/order_remote_datasource.dart';
import 'package:meeem_rider/data/models/rider_delivery_stats_model.dart';
import 'package:meeem_rider/data/models/rider_revenue_model.dart';
import 'package:meeem_rider/data/models/rider_settings_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DioClient dioClient;
  late EarningsRemoteDataSourceImpl earningsDataSource;
  late OrderRemoteDataSourceImpl orderDataSource;

  setUpAll(() async {
    final tempDir = Directory.systemTemp.createTempSync('delivery_stats_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => tempDir.path,
    );
    await GetStorage.init();
  });

  setUp(() {
    dioClient = DioClient();
    dioClient.dio.interceptors.clear();
    dioClient.dio.interceptors.add(MockInterceptor());
    earningsDataSource = EarningsRemoteDataSourceImpl(dioClient);
    orderDataSource = OrderRemoteDataSourceImpl(dioClient);
  });

  group('ApiEndpoints Delivery Stats Whitelist', () {
    test('whitelists /delivery-stats in isDocumentedEndpoint without polluting Part 1', () {
      expect(ApiEndpoints.isDocumentedEndpoint('/delivery-stats'), isTrue);
      expect(
        ApiEndpoints.isDocumentedEndpoint('https://www.meeemsl.com/mobileapi/rider/delivery-stats'),
        isTrue,
      );
      expect(ApiEndpoints.isDeliveryStatsEndpoint('/delivery-stats?period=month'), isTrue);
      expect(ApiEndpoints.isPart1Endpoint('/delivery-stats'), isFalse);
    });
  });

  group('Formatters.validateDateRange & formatApiDate', () {
    test('formats YYYY-MM-DD and rejects startDate > endDate', () {
      expect(Formatters.formatApiDate(DateTime(2026, 12, 9)), equals('2026-12-09'));
      expect(Formatters.validateDateRange('2026-12-01', '2026-12-09'), isNull);
      expect(Formatters.validateDateRange('2026-12-09', '2026-12-09'), isNull);
      expect(Formatters.validateDateRange('2026-12-10', '2026-12-09'), isNotNull);
      expect(Formatters.validateDateRange('not-a-date', '2026-12-09'), isNotNull);
    });
  });

  group('Delivery Stats Model Parsing', () {
    test('parses GET /mobileapi/rider/delivery-stats payload accurately', () {
      final json = {
        'filters': {
          'period': 'custom',
          'startDate': '2026-12-01T00:00:00.000Z',
          'endDate': '2026-12-09T23:59:59.999Z',
          'isCustom': true,
        },
        'summary': {
          'daily': {
            'label': 'Daily (Today)',
            'period': 'today',
            'deliveredCount': 4,
            'inProgressCount': 1,
            'offeredCount': 0,
            'cancelledCount': 0,
            'totalAssignedCount': 5,
            'earnings': 120.5,
            'prepaidEarnings': 70.0,
            'codEarnings': 50.5,
          },
          'weekly': {
            'label': 'Weekly (Last 7 Days)',
            'period': 'week',
            'deliveredCount': 26,
            'earnings': 815.0,
          },
          'thisWeek': {
            'label': 'This Week (Mon-Today)',
            'period': 'this_week',
            'deliveredCount': 11,
            'earnings': 340.0,
          },
          'monthly': {
            'label': 'Monthly (This Month)',
            'period': 'month',
            'deliveredCount': 34,
            'earnings': 1060.0,
          },
          'last30Days': {
            'label': 'Last 30 Days',
            'period': 'last_30_days',
            'deliveredCount': 98,
            'earnings': 2980.0,
          },
          'allTime': {
            'label': 'All Time',
            'period': 'all',
            'deliveredCount': 240,
            'earnings': 7450.0,
          },
          'custom': {
            'label': 'Custom (2026-12-01 to 2026-12-09)',
            'period': 'custom',
            'deliveredCount': 34,
            'earnings': 1060.0,
          },
        },
        'selectedRange': {
          'label': 'Custom (2026-12-01 to 2026-12-09)',
          'period': 'custom',
          'deliveredCount': 34,
          'earnings': 1060.0,
        },
        'dailyBreakdown': [
          {
            'date': '2026-12-01',
            'label': 'Dec 1',
            'deliveredCount': 5,
            'inProgressCount': 0,
            'offeredCount': 0,
            'cancelledCount': 1,
            'earnings': 150.0,
          },
          {
            'date': '2026-12-09',
            'label': 'Dec 9',
            'deliveredCount': 4,
            'inProgressCount': 1,
            'offeredCount': 0,
            'cancelledCount': 0,
            'earnings': 120.5,
          },
        ],
        'currency': 'NLe',
        'generatedAt': '2026-12-09T14:15:00.000Z',
      };

      final bundle = RiderDeliveryStatsBundleModel.fromJson(json);
      expect(bundle.daily.deliveredCount, equals(4));
      expect(bundle.daily.earnings, equals(120.5));
      expect(bundle.weekly.deliveredCount, equals(26));
      expect(bundle.thisWeek.deliveredCount, equals(11));
      expect(bundle.monthly.deliveredCount, equals(34));
      expect(bundle.last30Days.deliveredCount, equals(98));
      expect(bundle.allTime.deliveredCount, equals(240));
      expect(bundle.custom?.deliveredCount, equals(34));
      expect(bundle.selectedRange.period, equals('custom'));
      expect(bundle.dailyBreakdown.length, equals(2));
      expect(bundle.dailyBreakdown.last.label, equals('Dec 9'));
      expect(bundle.filters?.isCustom, isTrue);

      // Roundtrip serialization check
      final roundtrip = RiderDeliveryStatsBundleModel.fromJson(bundle.toJson());
      expect(roundtrip.daily.deliveredCount, equals(4));
      expect(roundtrip.dailyBreakdown.length, equals(2));
    });

    test('parses embedded deliveryStats in RiderSettingsModel and RiderRevenueDataModel', () {
      final settings = RiderSettingsModel.fromJson({
        'stats': {
          'completedDeliveriesCount': 240,
          'totalEarnings': 7450.0,
          'activeDeliveriesCount': 1,
          'dailyDeliveriesCount': 4,
          'weeklyDeliveriesCount': 26,
          'monthlyDeliveriesCount': 34,
          'deliveryStats': {
            'daily': {'label': 'Daily (Today)', 'period': 'today', 'deliveredCount': 4, 'earnings': 120.5},
            'weekly': {'label': 'Weekly (Last 7 Days)', 'period': 'week', 'deliveredCount': 26, 'earnings': 815.0},
            'monthly': {'label': 'Monthly (This Month)', 'period': 'month', 'deliveredCount': 34, 'earnings': 1060.0},
            'allTime': {'label': 'All Time', 'period': 'all', 'deliveredCount': 240, 'earnings': 7450.0},
            'dailyBreakdown': [
              {'date': '2026-12-09', 'label': 'Dec 9', 'deliveredCount': 4, 'earnings': 120.5},
            ],
          },
        },
      });

      expect(settings.stats?.dailyDeliveriesCount, equals(4));
      expect(settings.stats?.weeklyDeliveriesCount, equals(26));
      expect(settings.stats?.monthlyDeliveriesCount, equals(34));
      expect(settings.deliveryStats?.daily.deliveredCount, equals(4));
      expect(settings.deliveryStats?.dailyBreakdown.length, equals(1));

      final revenue = RiderRevenueDataModel.fromJson({
        'summary': {
          'totalDeliveredRevenue': 1060.0,
          'pendingInProgressRevenue': 30.0,
          'deliveredCount': 34,
          'inProgressCount': 1,
          'totalDeliveriesCount': 35,
          'currency': 'NLe',
        },
        'filters': {
          'status': 'all',
          'period': 'custom',
          'startDate': '2026-12-01',
          'endDate': '2026-12-09',
          'isCustom': true,
          'search': '',
        },
        'deliveryStats': {
          'daily': {'deliveredCount': 4, 'earnings': 120.5},
          'weekly': {'deliveredCount': 26, 'earnings': 815.0},
          'monthly': {'deliveredCount': 34, 'earnings': 1060.0},
          'custom': {'deliveredCount': 34, 'earnings': 1060.0},
          'selectedRange': {'period': 'custom', 'deliveredCount': 34, 'earnings': 1060.0},
        },
        'dailyBreakdown': [
          {'date': '2026-12-09', 'label': 'Dec 9', 'deliveredCount': 4, 'earnings': 120.5},
        ],
        'count': 0,
        'deliveries': [],
      });

      expect(revenue.filters.isCustom, isTrue);
      expect(revenue.filters.startDate, equals('2026-12-01'));
      expect(revenue.deliveryStats?.custom?.deliveredCount, equals(34));
      expect(revenue.dailyBreakdown.length, equals(1));
    });
  });

  group('DataSource End-to-End Integration with MockInterceptor', () {
    test('EarningsRemoteDataSource.getDeliveryStats fetches presets, custom range, and validates startDate > endDate', () async {
      final weekStats = await earningsDataSource.getDeliveryStats(period: 'week');
      expect(weekStats.daily.deliveredCount, equals(4));
      expect(weekStats.weekly.deliveredCount, equals(26));
      expect(weekStats.monthly.deliveredCount, equals(34));
      expect(weekStats.dailyBreakdown.length, equals(7));

      final customStats = await earningsDataSource.getDeliveryStats(
        startDate: '2026-12-01',
        endDate: '2026-12-09',
      );
      expect(customStats.custom, isNotNull);
      expect(customStats.selectedRange.period, equals('custom'));
      expect(customStats.filters?.isCustom, isTrue);

      await expectLater(
        () => earningsDataSource.getDeliveryStats(
          startDate: '2026-12-10',
          endDate: '2026-12-01',
        ),
        throwsA(isA<ServerException>().having((e) => e.statusCode, 'statusCode', 400)),
      );
    });

    test('EarningsRemoteDataSource.getRiderRevenue passes custom range & parses deliveryStats', () async {
      final rev = await earningsDataSource.getRiderRevenue(
        period: 'custom',
        startDate: '2026-12-01',
        endDate: '2026-12-09',
      );
      expect(rev.filters.period, equals('custom'));
      expect(rev.filters.isCustom, isTrue);
      expect(rev.deliveryStats, isNotNull);
      expect(rev.dailyBreakdown, isNotEmpty);

      await expectLater(
        () => earningsDataSource.getRiderRevenue(
          startDate: '2026-12-12',
          endDate: '2026-12-01',
        ),
        throwsA(isA<ServerException>()),
      );
    });

    test('OrderRemoteDataSource.getOrdersWithStats respects filtered empty results without returning stale cache', () async {
      final filteredClient = DioClient();
      filteredClient.dio.interceptors.clear();
      filteredClient.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'tab': 'completed',
                  'count': 0,
                  'counts': {'all': 10, 'active': 1, 'offered': 0, 'completed': 0, 'cancelled': 0},
                  'filters': {
                    'period': 'today',
                    'startDate': '2026-12-11T00:00:00.000Z',
                    'endDate': '2026-12-11T23:59:59.999Z',
                    'isCustom': false,
                    'search': '',
                  },
                  'deliveryStats': {
                    'daily': {'deliveredCount': 0, 'earnings': 0},
                    'selectedRange': {'period': 'today', 'deliveredCount': 0, 'earnings': 0},
                  },
                  'data': [],
                },
              ),
            );
          },
        ),
      );
      final ds = OrderRemoteDataSourceImpl(filteredClient);

      final result = await ds.getOrdersWithStats(
        statusFilter: 'delivered',
        period: 'today',
      );
      expect(result.orders, isEmpty);
      expect(result.counts?.all, equals(10));
      expect(result.deliveryStats?.daily.deliveredCount, equals(0));

      await expectLater(
        () => orderDataSource.getOrdersWithStats(
          statusFilter: 'delivered',
          startDate: '2026-12-11',
          endDate: '2026-12-01',
        ),
        throwsA(isA<ServerException>()),
      );
    });
  });
}
