import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:meeem_rider/core/error/failures.dart';
import 'package:meeem_rider/domain/entities/order_entity.dart';
import 'package:meeem_rider/domain/entities/rider_delivery_stats_entity.dart';
import 'package:meeem_rider/domain/entities/rider_ledger_entity.dart';
import 'package:meeem_rider/domain/entities/rider_revenue_entity.dart';
import 'package:meeem_rider/domain/usecases/dashboard/get_dashboard_summary_usecase.dart';
import 'package:meeem_rider/domain/usecases/dashboard/toggle_online_status_usecase.dart';
import 'package:meeem_rider/domain/usecases/earnings/get_balance_transactions_usecase.dart';
import 'package:meeem_rider/domain/usecases/earnings/get_delivery_stats_usecase.dart';
import 'package:meeem_rider/domain/usecases/earnings/get_earnings_breakdown_usecase.dart';
import 'package:meeem_rider/domain/usecases/earnings/get_payout_requests_usecase.dart';
import 'package:meeem_rider/domain/usecases/earnings/get_rider_revenue_usecase.dart';
import 'package:meeem_rider/domain/usecases/earnings/request_payout_usecase.dart';
import 'package:meeem_rider/domain/usecases/earnings/submit_payout_request_usecase.dart';
import 'package:meeem_rider/domain/usecases/notifications/get_unread_notifications_count_usecase.dart';
import 'package:meeem_rider/domain/usecases/orders/accept_order_usecase.dart';
import 'package:meeem_rider/domain/usecases/orders/decline_order_usecase.dart';
import 'package:meeem_rider/domain/usecases/orders/get_active_orders_usecase.dart';
import 'package:meeem_rider/domain/usecases/orders/get_incoming_order_usecase.dart';
import 'package:meeem_rider/domain/usecases/orders/get_order_details_usecase.dart';
import 'package:meeem_rider/domain/usecases/orders/get_order_history_usecase.dart';
import 'package:meeem_rider/domain/usecases/orders/get_orders_with_stats_usecase.dart';
import 'package:meeem_rider/domain/usecases/orders/update_order_status_usecase.dart';
import 'package:meeem_rider/presentation/modules/dashboard/controllers/dashboard_controller.dart';
import 'package:meeem_rider/presentation/modules/dashboard/views/dashboard_view.dart';
import 'package:meeem_rider/presentation/modules/earnings/controllers/earnings_controller.dart';
import 'package:meeem_rider/presentation/modules/earnings/views/earnings_view.dart';
import 'package:meeem_rider/presentation/modules/main_layout/controllers/main_layout_controller.dart';
import 'package:meeem_rider/presentation/modules/orders/controllers/orders_controller.dart';
import 'package:meeem_rider/presentation/modules/orders/views/order_history_view.dart';
import 'package:meeem_rider/presentation/widgets/delivery_stats_widgets.dart';

class MockToggleOnlineStatusUseCase extends Mock implements ToggleOnlineStatusUseCase {}
class MockGetDashboardSummaryUseCase extends Mock implements GetDashboardSummaryUseCase {}
class MockGetDeliveryStatsUseCase extends Mock implements GetDeliveryStatsUseCase {}
class MockGetActiveOrdersUseCase extends Mock implements GetActiveOrdersUseCase {}
class MockGetIncomingOrderUseCase extends Mock implements GetIncomingOrderUseCase {}
class MockAcceptOrderUseCase extends Mock implements AcceptOrderUseCase {}
class MockDeclineOrderUseCase extends Mock implements DeclineOrderUseCase {}
class MockUpdateOrderStatusUseCase extends Mock implements UpdateOrderStatusUseCase {}
class MockGetOrderHistoryUseCase extends Mock implements GetOrderHistoryUseCase {}
class MockGetOrdersWithStatsUseCase extends Mock implements GetOrdersWithStatsUseCase {}
class MockGetOrderDetailsUseCase extends Mock implements GetOrderDetailsUseCase {}
class MockGetUnreadNotificationsCountUseCase extends Mock implements GetUnreadNotificationsCountUseCase {}
class MockGetRiderRevenueUseCase extends Mock implements GetRiderRevenueUseCase {}
class MockGetEarningsBreakdownUseCase extends Mock implements GetEarningsBreakdownUseCase {}
class MockRequestPayoutUseCase extends Mock implements RequestPayoutUseCase {}
class MockGetBalanceTransactionsUseCase extends Mock implements GetBalanceTransactionsUseCase {}
class MockGetPayoutRequestsUseCase extends Mock implements GetPayoutRequestsUseCase {}
class MockSubmitPayoutRequestUseCase extends Mock implements SubmitPayoutRequestUseCase {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockToggleOnlineStatusUseCase mockToggleOnline;
  late MockGetDashboardSummaryUseCase mockGetSummary;
  late MockGetDeliveryStatsUseCase mockGetDeliveryStats;
  late MockGetActiveOrdersUseCase mockGetActiveOrders;
  late MockGetIncomingOrderUseCase mockGetIncomingOrder;
  late MockAcceptOrderUseCase mockAcceptOrder;
  late MockDeclineOrderUseCase mockDeclineOrder;
  late MockUpdateOrderStatusUseCase mockUpdateStatus;
  late MockGetOrderHistoryUseCase mockGetHistory;
  late MockGetOrdersWithStatsUseCase mockGetOrdersWithStats;
  late MockGetOrderDetailsUseCase mockGetDetails;

  final sampleSummaryWithDeliveryStats = <String, dynamic>{
    'todayEarnings': 120.5,
    'todayDeliveries': 4,
    'totalTrips': 240,
    'totalEarnings': 7450.0,
    'completedDeliveriesCount': 240,
    'deliveryStats': {
      'summary': {
        'daily': {
          'label': 'Daily (Today)',
          'period': 'today',
          'deliveredCount': 4,
          'inProgressCount': 1,
          'totalAssignedCount': 5,
          'earnings': 120.5,
        },
        'weekly': {
          'label': 'Weekly (Last 7 Days)',
          'period': 'week',
          'deliveredCount': 26,
          'inProgressCount': 1,
          'totalAssignedCount': 29,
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
          'totalAssignedCount': 253,
          'earnings': 7450.0,
        },
      },
      'selectedRange': {
        'label': 'Weekly (Last 7 Days)',
        'period': 'week',
        'deliveredCount': 26,
        'earnings': 815.0,
      },
      'dailyBreakdown': [
        {'date': '2026-12-08', 'label': 'Dec 8', 'deliveredCount': 3, 'earnings': 90.0},
        {'date': '2026-12-09', 'label': 'Dec 9', 'deliveredCount': 4, 'earnings': 120.5},
      ],
      'currency': 'NLe',
    },
  };

  final deliveredToday = List.generate(
    4,
    (idx) => OrderEntity(
      id: 'ord_today_$idx',
      orderNumber: 'meeem000010$idx',
      status: OrderStatus.delivered,
      customerName: 'Customer $idx',
      customerPhone: '+2327600000$idx',
      customerAvatar: '',
      pickupName: 'Store $idx',
      pickupAddress: 'Freetown',
      pickupPhone: '+2327611111$idx',
      dropoffAddress: 'Wilkinson Rd',
      pickupLat: 8.48,
      pickupLng: -13.23,
      dropoffLat: 8.47,
      dropoffLng: -13.24,
      items: const [],
      subtotal: 200,
      riderEarnings: 30.0,
      distanceKm: 2.0,
      estimatedDurationMin: 15,
      createdAt: DateTime(2026, 12, 9, 10 + idx),
    ),
  );

  setUp(() {
    Get.testMode = true;
    Get.reset();
    mockToggleOnline = MockToggleOnlineStatusUseCase();
    mockGetSummary = MockGetDashboardSummaryUseCase();
    mockGetDeliveryStats = MockGetDeliveryStatsUseCase();
    mockGetActiveOrders = MockGetActiveOrdersUseCase();
    mockGetIncomingOrder = MockGetIncomingOrderUseCase();
    mockAcceptOrder = MockAcceptOrderUseCase();
    mockDeclineOrder = MockDeclineOrderUseCase();
    mockUpdateStatus = MockUpdateOrderStatusUseCase();
    mockGetHistory = MockGetOrderHistoryUseCase();
    mockGetOrdersWithStats = MockGetOrdersWithStatsUseCase();
    mockGetDetails = MockGetOrderDetailsUseCase();

    when(() => mockGetSummary())
        .thenAnswer((_) async => Right(sampleSummaryWithDeliveryStats));
    when(() => mockGetActiveOrders()).thenAnswer((_) async => const Right([]));
    when(() => mockToggleOnline(any())).thenAnswer((_) async => const Right(true));
    when(() => mockGetOrdersWithStats(
          statusFilter: any(named: 'statusFilter'),
          period: any(named: 'period'),
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
          search: any(named: 'search'),
        )).thenAnswer(
      (invocation) async {
        final period = invocation.namedArguments[#period] as String?;
        final orders = period == 'today' ? deliveredToday : deliveredToday.take(2).toList();
        return Right(
          RiderOrdersPageResultEntity(
            orders: orders,
            deliveryStats: RiderDeliveryStatsBundleEntity(
              daily: const DeliveryBucketStatsEntity(
                label: 'Daily (Today)',
                period: 'today',
                deliveredCount: 4,
                earnings: 120.5,
              ),
              selectedRange: DeliveryBucketStatsEntity(
                label: period == 'today' ? 'Daily (Today)' : 'All Time',
                period: period ?? 'all',
                deliveredCount: orders.length,
                earnings: orders.length * 30.0,
              ),
            ),
          ),
        );
      },
    );
  });

  tearDown(() {
    Get.closeAllSnackbars();
    Get.reset();
  });

  testWidgets(
      'DashboardView shows Daily, Weekly, Monthly, All Time cards + DailyBreakdownChartCard without overflow on 360px screen',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dashCtrl = DashboardController(
      toggleOnlineStatusUseCase: mockToggleOnline,
      getDashboardSummaryUseCase: mockGetSummary,
      getDeliveryStatsUseCase: mockGetDeliveryStats,
      getActiveOrdersUseCase: mockGetActiveOrders,
      getIncomingOrderUseCase: mockGetIncomingOrder,
      acceptOrderUseCase: mockAcceptOrder,
      declineOrderUseCase: mockDeclineOrder,
      updateOrderStatusUseCase: mockUpdateStatus,
    );
    Get.put<DashboardController>(dashCtrl);

    await tester.pumpWidget(const GetMaterialApp(home: DashboardView()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.byType(DeliveryStatsSummaryGrid), findsOneWidget);
    expect(find.text('Daily (Today)'), findsOneWidget);
    expect(find.text('Weekly (7 Days)'), findsOneWidget);
    expect(find.text('Monthly (This Month)'), findsOneWidget);
    expect(find.text('All Time'), findsOneWidget);
    expect(find.text('This week (Mon–Today): 11'), findsOneWidget);
    expect(find.text('Past 30 days: 98'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byType(DailyBreakdownChartCard),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.byType(DailyBreakdownChartCard), findsOneWidget);
    expect(find.text('Dec 8'), findsOneWidget);
    expect(find.text('Dec 9'), findsOneWidget);

    // Toggle Trips -> NLe metric
    await tester.tap(find.text('NLe'));
    await tester.pump();
    expect(find.text('121'), findsOneWidget);
  });

  testWidgets(
      'Tapping Daily (Today) card switches tab to Orders with status=delivered & period=today matching count',
      (tester) async {
    final mainCtrl = MainLayoutController();
    Get.put<MainLayoutController>(mainCtrl);

    final ordersCtrl = OrdersController(
      getActiveOrdersUseCase: mockGetActiveOrders,
      updateOrderStatusUseCase: mockUpdateStatus,
      getOrderHistoryUseCase: mockGetHistory,
      getOrdersWithStatsUseCase: mockGetOrdersWithStats,
      getOrderDetailsUseCase: mockGetDetails,
    );
    Get.put<OrdersController>(ordersCtrl);

    final dashCtrl = DashboardController(
      toggleOnlineStatusUseCase: mockToggleOnline,
      getDashboardSummaryUseCase: mockGetSummary,
      getDeliveryStatsUseCase: mockGetDeliveryStats,
      getActiveOrdersUseCase: mockGetActiveOrders,
      getIncomingOrderUseCase: mockGetIncomingOrder,
      acceptOrderUseCase: mockAcceptOrder,
      declineOrderUseCase: mockDeclineOrder,
      updateOrderStatusUseCase: mockUpdateStatus,
    );
    Get.put<DashboardController>(dashCtrl);

    await tester.pumpWidget(const GetMaterialApp(home: DashboardView()));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Daily (Today)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Daily (Today)'));
    await tester.pumpAndSettle();

    expect(mainCtrl.currentIndex.value, equals(1));
    expect(ordersCtrl.historyFilter.value, equals('delivered'));
    expect(ordersCtrl.selectedPeriod.value, equals('today'));
    expect(ordersCtrl.orderHistory.length, equals(4));

    // Render OrderHistoryView and verify active range banner & period bar
    await tester.pumpWidget(const GetMaterialApp(home: OrderHistoryView()));
    await tester.pumpAndSettle();
    expect(find.byType(DeliveryPeriodFilterBar), findsOneWidget);
    expect(find.textContaining('Daily (Today) • 4 delivered'), findsOneWidget);
  });

  testWidgets('Custom date range and invalid startDate > endDate validation behave safely',
      (tester) async {
    when(() => mockGetDeliveryStats(
          period: any(named: 'period'),
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
          includeBreakdown: any(named: 'includeBreakdown'),
        )).thenAnswer(
      (_) async => const Right(
        RiderDeliveryStatsBundleEntity(
          daily: DeliveryBucketStatsEntity(label: 'Daily (Today)', period: 'today', deliveredCount: 4, earnings: 120.5),
          weekly: DeliveryBucketStatsEntity(label: 'Weekly (Last 7 Days)', period: 'week', deliveredCount: 26, earnings: 815.0),
          monthly: DeliveryBucketStatsEntity(label: 'Monthly (This Month)', period: 'month', deliveredCount: 34, earnings: 1060.0),
          allTime: DeliveryBucketStatsEntity(label: 'All Time', period: 'all', deliveredCount: 240, earnings: 7450.0),
          custom: DeliveryBucketStatsEntity(
            label: 'Custom (2026-12-01 to 2026-12-09)',
            period: 'custom',
            deliveredCount: 18,
            earnings: 560.0,
          ),
          selectedRange: DeliveryBucketStatsEntity(
            label: 'Custom (2026-12-01 to 2026-12-09)',
            period: 'custom',
            deliveredCount: 18,
            earnings: 560.0,
          ),
          dailyBreakdown: [
            DailyBreakdownPointEntity(date: '2026-12-01', label: 'Dec 1', deliveredCount: 9, earnings: 280.0),
            DailyBreakdownPointEntity(date: '2026-12-09', label: 'Dec 9', deliveredCount: 9, earnings: 280.0),
          ],
        ),
      ),
    );

    final dashCtrl = DashboardController(
      toggleOnlineStatusUseCase: mockToggleOnline,
      getDashboardSummaryUseCase: mockGetSummary,
      getDeliveryStatsUseCase: mockGetDeliveryStats,
      getActiveOrdersUseCase: mockGetActiveOrders,
      getIncomingOrderUseCase: mockGetIncomingOrder,
      acceptOrderUseCase: mockAcceptOrder,
      declineOrderUseCase: mockDeclineOrder,
      updateOrderStatusUseCase: mockUpdateStatus,
    );
    Get.put<DashboardController>(dashCtrl);

    await tester.pumpWidget(const GetMaterialApp(home: DashboardView()));
    await tester.pumpAndSettle();

    // Invalid range: startDate > endDate should set statsError WITHOUT calling API
    await dashCtrl.fetchDeliveryStats(
      period: 'custom',
      startDate: '2026-12-10',
      endDate: '2026-12-01',
    );
    expect(dashCtrl.statsError.value, contains('startDate cannot be after endDate'));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    verifyNever(() => mockGetDeliveryStats(
          period: any(named: 'period'),
          startDate: '2026-12-10',
          endDate: '2026-12-01',
          includeBreakdown: any(named: 'includeBreakdown'),
        ));

    // Valid custom range updates Custom Range card & breakdown
    await dashCtrl.fetchDeliveryStats(
      period: 'custom',
      startDate: '2026-12-01',
      endDate: '2026-12-09',
    );
    await tester.pumpAndSettle();
    expect(dashCtrl.statsError.value, isNull);
    expect(find.text('Custom Range'), findsOneWidget);
    expect(find.text('Custom (2026-12-01 to 2026-12-09)'), findsOneWidget);
    expect(find.text('Custom Range Breakdown'), findsOneWidget);

    // HTTP 400 from backend handled gracefully
    when(() => mockGetDeliveryStats(
          period: any(named: 'period'),
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
          includeBreakdown: any(named: 'includeBreakdown'),
        )).thenAnswer(
      (_) async => const Left(ServerFailure(message: 'Invalid date range', statusCode: 400)),
    );
    await dashCtrl.fetchDeliveryStats(period: 'custom', startDate: '2026-12-01', endDate: '2026-12-05');
    expect(dashCtrl.statsError.value, equals('Invalid date range'));

    // Drain GetX snackbar timer & animation completely before widget tree disposal
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('EarningsView displays expanded period bar, custom date pill, and DailyBreakdownChartCard',
      (tester) async {
    final mockGetRev = MockGetRiderRevenueUseCase();
    final mockGetEarn = MockGetEarningsBreakdownUseCase();
    final mockReqPay = MockRequestPayoutUseCase();
    final mockGetLedger = MockGetBalanceTransactionsUseCase();
    final mockGetPayouts = MockGetPayoutRequestsUseCase();
    final mockSubPay = MockSubmitPayoutRequestUseCase();

    when(() => mockGetRev(
          status: any(named: 'status'),
          period: any(named: 'period'),
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
          search: any(named: 'search'),
        )).thenAnswer(
      (inv) async {
        final period = inv.namedArguments[#period] as String;
        final startDate = inv.namedArguments[#startDate] as String?;
        final endDate = inv.namedArguments[#endDate] as String?;
        return Right(
          RiderRevenueDataEntity(
            summary: const RiderRevenueSummaryEntity(
              netBalance: 450,
              totalDeliveredRevenue: 1060,
              pendingInProgressRevenue: 30,
              deliveredCount: 34,
              inProgressCount: 1,
              totalDeliveriesCount: 35,
            ),
            filters: RiderRevenueFiltersEntity(
              period: period,
              startDate: startDate,
              endDate: endDate,
              isCustom: period == 'custom',
            ),
            count: 0,
            deliveries: const [],
            deliveryStats: const RiderDeliveryStatsBundleEntity(
              selectedRange: DeliveryBucketStatsEntity(
                label: 'Custom (2026-12-01 to 2026-12-09)',
                period: 'custom',
                deliveredCount: 18,
                earnings: 560.0,
              ),
            ),
            dailyBreakdown: const [
              DailyBreakdownPointEntity(
                date: '2026-12-01',
                label: 'Dec 1',
                deliveredCount: 5,
                earnings: 150.0,
              ),
              DailyBreakdownPointEntity(
                date: '2026-12-09',
                label: 'Dec 9',
                deliveredCount: 4,
                earnings: 120.5,
              ),
            ],
          ),
        );
      },
    );
    when(() => mockGetLedger()).thenAnswer(
      (_) async => const Right(
        RiderBalanceLedgerEntity(
          netBalance: 450,
          balanceCreditsTotal: 1060,
          balanceDebitsTotal: 0,
          transactions: [],
        ),
      ),
    );
    when(() => mockGetPayouts()).thenAnswer(
      (_) async => const Right(RiderPayoutStatusEntity(netBalance: 450, history: [])),
    );

    final earningsCtrl = EarningsController(
      getRiderRevenueUseCase: mockGetRev,
      getDeliveryStatsUseCase: mockGetDeliveryStats,
      getEarningsBreakdownUseCase: mockGetEarn,
      requestPayoutUseCase: mockReqPay,
      getBalanceTransactionsUseCase: mockGetLedger,
      getPayoutRequestsUseCase: mockGetPayouts,
      submitPayoutRequestUseCase: mockSubPay,
    );
    Get.put<EarningsController>(earningsCtrl);

    await tester.pumpWidget(const GetMaterialApp(home: EarningsView()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    earningsCtrl.setCustomDateRange('2026-12-01', '2026-12-09');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.scrollUntilVisible(
      find.byType(DailyBreakdownChartCard),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();

    expect(find.byType(DeliveryPeriodFilterBar), findsOneWidget);
    expect(find.text('Range: 2026-12-01 to 2026-12-09'), findsOneWidget);
    expect(find.byType(DailyBreakdownChartCard), findsOneWidget);
    expect(find.text('Custom Range Daily Breakdown'), findsOneWidget);
    expect(find.text('Dec 1'), findsOneWidget);
    expect(find.text('Dec 9'), findsOneWidget);
  });
}
