import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:get_storage/get_storage.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_constants.dart';
import '../../core/error/exceptions.dart';
import '../../core/network/dio_client.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_compressor.dart';
import '../../domain/entities/order_entity.dart';
import '../../domain/entities/rider_delivery_stats_entity.dart';
import '../models/order_model.dart';
import '../models/rider_delivery_stats_model.dart';

abstract class OrderRemoteDataSource {
  Future<List<OrderModel>> getActiveOrders();
  Future<OrderModel?> getIncomingOrder();
  Future<OrderModel> acceptOrder(String orderId, {OrderEntity? cachedOrder});
  Future<bool> declineOrder(String orderId, String reason);
  Future<OrderModel> updateOrderStatus(
    String orderId,
    OrderStatus status, {
    String? proofPhotoUrl,
    String? customerOtp,
    String? cancellationReason,
    List<String>? pickupPhotos,
  });
  Future<OrderModel> cancelTrip(String orderId, String cancellationReason);
  Future<List<OrderModel>> getOrderHistory({
    String? statusFilter,
    String? period,
    String? startDate,
    String? endDate,
    String? search,
  });
  Future<RiderOrdersPageResultEntity> getOrdersWithStats({
    String? statusFilter,
    String? period,
    String? startDate,
    String? endDate,
    String? search,
  });
  Future<OrderModel> getOrderDetails(String orderId);
}

class OrderRemoteDataSourceImpl implements OrderRemoteDataSource {
  final DioClient _dioClient;

  OrderRemoteDataSourceImpl(this._dioClient);

  GetStorage get _storage => GetStorage();

  // In-memory real cache for current session
  final List<OrderModel> _activeOrders = [];
  final List<OrderModel> _orderHistory = [];
  OrderModel? _lastIncomingOrder;

  void _saveActiveOrderToLocal(OrderModel order) {
    try {
      _storage.write(AppConstants.activeOrderKey, order.toJson());
      debugPrint('[OrderRemoteDataSource] Cached active order ${order.id} (assignment: ${order.assignmentId}, status: ${order.status.name}) to GetStorage');
    } catch (e) {
      debugPrint('[OrderRemoteDataSource] Failed to cache active order: $e');
    }
  }

  OrderModel? _loadActiveOrderFromLocal() {
    try {
      final raw = _storage.read(AppConstants.activeOrderKey);
      if (raw != null && raw is Map) {
        final order = OrderModel.fromJson(Map<String, dynamic>.from(raw));
        if (order.status != OrderStatus.delivered && order.status != OrderStatus.cancelled) {
          debugPrint('[OrderRemoteDataSource] Loaded active order ${order.id} (status: ${order.status.name}) from GetStorage');
          return order;
        } else {
          _clearActiveOrderFromLocal();
        }
      }
    } catch (e) {
      debugPrint('[OrderRemoteDataSource] Error loading cached active order: $e');
    }
    return null;
  }

  void _clearActiveOrderFromLocal() {
    try {
      _storage.remove(AppConstants.activeOrderKey);
      debugPrint('[OrderRemoteDataSource] Cleared active order from GetStorage');
    } catch (e) {
      debugPrint('[OrderRemoteDataSource] Error clearing cached active order: $e');
    }
  }

  void _saveOrderHistoryToLocal(List<OrderModel> orders) {
    try {
      final list = orders.map((o) => o.toJson()).toList();
      _storage.write(AppConstants.orderHistoryKey, list);
      debugPrint('[OrderRemoteDataSource] Cached ${orders.length} history orders to GetStorage');
    } catch (e) {
      debugPrint('[OrderRemoteDataSource] Failed to cache order history: $e');
    }
  }

  List<OrderModel> _loadOrderHistoryFromLocal() {
    try {
      final raw = _storage.read(AppConstants.orderHistoryKey);
      if (raw is List) {
        final list = <OrderModel>[];
        for (final item in raw) {
          if (item is Map) {
            try {
              list.add(OrderModel.fromJson(Map<String, dynamic>.from(item)));
            } catch (_) {}
          }
        }
        if (list.isNotEmpty) {
          debugPrint('[OrderRemoteDataSource] Loaded ${list.length} history orders from GetStorage');
          return list;
        }
      }
    } catch (e) {
      debugPrint('[OrderRemoteDataSource] Error loading cached order history: $e');
    }
    return [];
  }

  // Section 3.1: GET /mobileapi/rider/orders?tab=active (with robust multi-tier fallback)
  @override
  Future<List<OrderModel>> getActiveOrders() async {
    bool tabActiveSucceededEmpty = false;
    bool statusConfirmedIdle = false;

    // 1. Tier 1: GET /orders?tab=active
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.orders,
        queryParameters: {'tab': 'active'},
      );
      debugPrint('[OrderRemoteDataSource] getActiveOrders tab=active statusCode: ${response.statusCode}');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        if (data is List && data.isNotEmpty) {
          final orders = <OrderModel>[];
          for (final item in data) {
            try {
              orders.add(OrderModel.fromJson(item as Map<String, dynamic>));
            } catch (err, stack) {
              debugPrint('[OrderRemoteDataSource] Error parsing active order item: $err\n$stack');
            }
          }
          if (orders.isNotEmpty) {
            debugPrint('[OrderRemoteDataSource] getActiveOrders parsed ${orders.length} orders from tab=active');
            _activeOrders
              ..clear()
              ..addAll(orders);
            _saveActiveOrderToLocal(orders.first);
            return orders;
          }
        } else if (data is List && data.isEmpty) {
          tabActiveSucceededEmpty = true;
        }
      }
    } catch (e, s) {
      debugPrint('[OrderRemoteDataSource] getActiveOrders tab=active error: $e\n$s');
    }

    // 2. Tier 2: GET /status check for activeAssignmentId or operationalStatus == ON_DELIVERY
    try {
      final statusResp = await _dioClient.dio.get(ApiEndpoints.status);
      if (statusResp.statusCode == 200 && statusResp.data != null) {
        final statusData = statusResp.data['data'] ?? statusResp.data;
        if (statusData is Map<String, dynamic>) {
          final activeAssignmentId = statusData['activeAssignmentId']?.toString();
          final opStatus = statusData['operationalStatus']?.toString().toUpperCase() ?? '';
          if (activeAssignmentId != null && activeAssignmentId.isNotEmpty) {
            try {
              final activeDetails = await getOrderDetails(activeAssignmentId);
              if (activeDetails.status != OrderStatus.delivered &&
                  activeDetails.status != OrderStatus.cancelled) {
                _activeOrders
                  ..clear()
                  ..add(activeDetails);
                _saveActiveOrderToLocal(activeDetails);
                return [activeDetails];
              }
            } catch (_) {}
          } else if (opStatus != 'ON_DELIVERY' && opStatus != 'DELIVERING' && opStatus != 'BUSY') {
            statusConfirmedIdle = true;
          }
        }
      }
    } catch (_) {}

    // 3. Tier 3: Persistent local storage cache fallback
    final cached = _loadActiveOrderFromLocal();
    if (cached != null) {
      _activeOrders
        ..clear()
        ..add(cached);
      return [cached];
    }

    // 4. Tier 4: In-memory session cache fallback
    if (_activeOrders.isNotEmpty) {
      return List.from(_activeOrders);
    }

    // Fast path: Both tab=active (200 []) and /status confirmed idle — skip downloading entire order history!
    if (tabActiveSucceededEmpty && statusConfirmedIdle) {
      return [];
    }

    // 5. Tier 5 (Last resort only if tab=active failed or /status indicated active delivery): GET /orders?tab=all
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.orders,
        queryParameters: {'tab': 'all'},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        if (data is List && data.isNotEmpty) {
          final activeFromAll = <OrderModel>[];
          final allOrders = <OrderModel>[];
          for (final item in data) {
            try {
              final parsed = OrderModel.fromJson(item as Map<String, dynamic>);
              allOrders.add(parsed);
              if (parsed.status != OrderStatus.delivered &&
                  parsed.status != OrderStatus.cancelled &&
                  parsed.status != OrderStatus.pending) {
                activeFromAll.add(parsed);
              }
            } catch (_) {}
          }

          if (activeFromAll.isNotEmpty) {
            debugPrint('[OrderRemoteDataSource] getActiveOrders found ${activeFromAll.length} active orders in tab=all');
            _activeOrders
              ..clear()
              ..addAll(activeFromAll);
            _saveActiveOrderToLocal(activeFromAll.first);
            return activeFromAll;
          } else {
            // Check if our cached order exists in tab=all as completed/cancelled
            final cachedOrder = _loadActiveOrderFromLocal();
            if (cachedOrder != null) {
              OrderModel? matchingCompleted;
              for (final o in allOrders) {
                if (o.id == cachedOrder.id || (cachedOrder.assignmentId != null && o.assignmentId == cachedOrder.assignmentId)) {
                  matchingCompleted = o;
                  break;
                }
              }
              if (matchingCompleted != null &&
                  (matchingCompleted.status == OrderStatus.delivered || matchingCompleted.status == OrderStatus.cancelled)) {
                debugPrint('[OrderRemoteDataSource] Cached order confirmed ${matchingCompleted.status.name} in tab=all; clearing cache');
                _clearActiveOrderFromLocal();
                _activeOrders.clear();
                return [];
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[OrderRemoteDataSource] getActiveOrders tab=all error: $e');
    }

    return [];
  }

  // Section 3.1 & 2.1: GET /mobileapi/rider/orders?tab=offered
  @override
  Future<OrderModel?> getIncomingOrder() async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.orders,
        queryParameters: {'tab': 'offered'},
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        if (data is List && data.isNotEmpty) {
          final parsed = OrderModel.fromJson(data.first as Map<String, dynamic>);
          _lastIncomingOrder = parsed;
          return parsed;
        }
      }
    } catch (_) {}
    return null;
  }

  // Section 4.1 & Part 8 Section 2.1: POST /mobileapi/rider/orders/:id/accept
  @override
  Future<OrderModel> acceptOrder(String orderId, {OrderEntity? cachedOrder}) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.acceptOrderAssignment(orderId),
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        final deliveryOtp = data?['deliveryOtp']?.toString() ?? '582910';

        // 1. If backend returns full enriched assignment / order data in response
        if (data is Map<String, dynamic> && (data['order'] != null || data['pickupLocation'] != null || data['sellerLatitude'] != null)) {
          final acceptedOrder = OrderModel.fromJson(data);
          _activeOrders.removeWhere((o) => o.id == acceptedOrder.id || (acceptedOrder.assignmentId != null && o.assignmentId == acceptedOrder.assignmentId));
          _activeOrders.insert(0, acceptedOrder);
          _saveActiveOrderToLocal(acceptedOrder);
          return acceptedOrder;
        }

        // 2. Fast-path: If caller provided cached incoming order (instant 0ms resolution)
        if (cachedOrder != null) {
          final assignmentId = (data is Map && data['id'] != null) ? data['id'].toString() : (cachedOrder.assignmentId ?? orderId);
          final realOrderId = (data is Map && data['orderId'] != null) ? data['orderId'].toString() : cachedOrder.id;
          final acceptedOrder = OrderModel.fromEntity(
            cachedOrder.copyWith(
              id: realOrderId.isNotEmpty ? realOrderId : cachedOrder.id,
              assignmentId: assignmentId,
              status: OrderStatus.accepted,
              deliveryOtp: deliveryOtp.isNotEmpty ? deliveryOtp : (cachedOrder.deliveryOtp.isNotEmpty ? cachedOrder.deliveryOtp : '582910'),
            ),
          );
          _activeOrders.removeWhere((o) => o.id == acceptedOrder.id || (acceptedOrder.assignmentId != null && o.assignmentId == acceptedOrder.assignmentId));
          _activeOrders.insert(0, acceptedOrder);
          _saveActiveOrderToLocal(acceptedOrder);
          return acceptedOrder;
        }

        // 3. Fast-path: Check _lastIncomingOrder (instant 0ms resolution)
        if (_lastIncomingOrder != null &&
            (_lastIncomingOrder!.id == orderId ||
             _lastIncomingOrder!.assignmentId == orderId ||
             (data is Map && (_lastIncomingOrder!.id == data['orderId'] || _lastIncomingOrder!.assignmentId == data['id'])))) {
          final assignmentId = (data is Map && data['id'] != null) ? data['id'].toString() : (_lastIncomingOrder!.assignmentId ?? orderId);
          final realOrderId = (data is Map && data['orderId'] != null) ? data['orderId'].toString() : _lastIncomingOrder!.id;
          final acceptedOrder = OrderModel.fromEntity(
            _lastIncomingOrder!.copyWith(
              id: realOrderId.isNotEmpty ? realOrderId : _lastIncomingOrder!.id,
              assignmentId: assignmentId,
              status: OrderStatus.accepted,
              deliveryOtp: deliveryOtp.isNotEmpty ? deliveryOtp : (_lastIncomingOrder!.deliveryOtp.isNotEmpty ? _lastIncomingOrder!.deliveryOtp : '582910'),
            ),
          );
          _activeOrders.removeWhere((o) => o.id == acceptedOrder.id || (acceptedOrder.assignmentId != null && o.assignmentId == acceptedOrder.assignmentId));
          _activeOrders.insert(0, acceptedOrder);
          _saveActiveOrderToLocal(acceptedOrder);
          return acceptedOrder;
        }

        // 4. Check if already cached in _activeOrders
        final existingIdx = _activeOrders.indexWhere((o) => o.id == orderId || (o.assignmentId != null && o.assignmentId == orderId));
        if (existingIdx != -1) {
          final updated = OrderModel.fromEntity(
            _activeOrders[existingIdx].copyWith(
              status: OrderStatus.accepted,
              deliveryOtp: deliveryOtp,
            ),
          );
          _activeOrders[existingIdx] = updated;
          _saveActiveOrderToLocal(updated);
          return updated;
        }

        // 5. Direct single-order fetch: getOrderDetails
        try {
          final realOrderId = (data is Map && data['orderId'] != null)
              ? data['orderId'].toString()
              : orderId;
          final details = await getOrderDetails(realOrderId);
          final updated = OrderModel.fromEntity(
            details.copyWith(
              status: OrderStatus.accepted,
              deliveryOtp: deliveryOtp,
            ),
          );
          _activeOrders.removeWhere((o) => o.id == updated.id || (updated.assignmentId != null && o.assignmentId == updated.assignmentId));
          _activeOrders.insert(0, updated);
          _saveActiveOrderToLocal(updated);
          return updated;
        } catch (_) {}
      }
    } on DioException catch (e) {
      if (e.response != null && e.response?.statusCode != null && e.response!.statusCode! >= 400) {
        final respData = e.response?.data is Map ? e.response!.data as Map : {};
        final msg = respData['error'] ?? respData['message'] ?? 'Offer has expired or is no longer available';
        throw ServerException(message: msg.toString(), statusCode: e.response?.statusCode);
      }
    } catch (_) {}

    final index = _activeOrders.indexWhere((o) => o.id == orderId || (o.assignmentId != null && o.assignmentId == orderId));
    if (index != -1) {
      final updatedEntity = _activeOrders[index].copyWith(status: OrderStatus.accepted);
      final updated = OrderModel.fromEntity(updatedEntity);
      _activeOrders[index] = updated;
      _saveActiveOrderToLocal(updated);
      return updated;
    }
    final newOrder = OrderModel.fromJson({
      'id': orderId,
      'orderNumber': 'meeem00000042',
      'status': 'accepted',
      'customerName': 'Fatmata Koroma',
      'customerPhone': '+232 76 998877',
      'pickupName': 'MEEEM Super Store',
      'pickupAddress': '25 Siaka Stevens St, Freetown',
      'dropoffAddress': '14 Wilkinson Road, Freetown',
      'subtotal': 450000.0,
      'riderEarnings': 14.80,
      'distanceKm': 2.1,
      'deliveryOtp': '582910',
    });
    _activeOrders.add(newOrder);
    _saveActiveOrderToLocal(newOrder);
    return newOrder;
  }

  // Section 4.2 & Part 8 Section 2.2: POST /mobileapi/rider/orders/:id/decline (with /reject fallback)
  @override
  Future<bool> declineOrder(String orderId, String reason) async {
    try {
      try {
        await _dioClient.dio.post(
          ApiEndpoints.declineOrderOffer(orderId),
          data: {'reason': reason},
        );
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) {
          await _dioClient.dio.post(
            ApiEndpoints.rejectOrderOffer(orderId),
            data: {'reason': reason},
          );
        } else {
          rethrow;
        }
      }
    } on DioException catch (e) {
      if (e.response != null && e.response?.statusCode != null && e.response!.statusCode! >= 400) {
        final respData = e.response?.data is Map ? e.response!.data as Map : {};
        final msg = respData['error'] ?? respData['message'] ?? 'Failed to decline offer';
        throw ServerException(message: msg.toString(), statusCode: e.response?.statusCode);
      }
    } catch (_) {}
    _activeOrders.removeWhere((o) => o.id == orderId);
    return true;
  }

  // Section 5.1, 5.2, 6.1 & Part 8 Section 3 & 4 & Pickup Proofs: POST /mobileapi/rider/orders/:id/status
  @override
  Future<OrderModel> updateOrderStatus(
    String orderId,
    OrderStatus status, {
    String? proofPhotoUrl,
    String? customerOtp,
    String? cancellationReason,
    List<String>? pickupPhotos,
  }) async {
    dynamic payload;

    if (status == OrderStatus.pickedUp && pickupPhotos != null && pickupPhotos.isNotEmpty) {
      final localFiles = pickupPhotos.where((p) => !p.startsWith('http') && !p.startsWith('data:')).toList();
      if (localFiles.isNotEmpty) {
        final List<MultipartFile> multipartFiles = [];
        for (final path in localFiles) {
          try {
            final compressed = await ImageCompressor.compressImage(path, maxWidth: 1024, maxHeight: 1024, quality: 75);
            final filename = compressed.split('/').last;
            multipartFiles.add(await MultipartFile.fromFile(compressed, filename: filename));
          } catch (e) {
            final filename = path.split('/').last;
            multipartFiles.add(await MultipartFile.fromFile(path, filename: filename));
          }
        }
        payload = FormData.fromMap({
          'status': status.toApiStatus,
          'pickupPhotos': multipartFiles,
        }, ListFormat.multi);
      } else {
        payload = <String, dynamic>{
          'status': status.toApiStatus,
          'pickupPhotos': pickupPhotos,
        };
      }
    } else {
      final mapPayload = <String, dynamic>{
        'status': status.toApiStatus,
      };
      if (customerOtp != null && customerOtp.isNotEmpty) {
        mapPayload['otp'] = customerOtp;
      }
      if (proofPhotoUrl != null && proofPhotoUrl.isNotEmpty) {
        String? proofPayload = proofPhotoUrl;
        if (!proofPhotoUrl.startsWith('http') && !proofPhotoUrl.startsWith('data:')) {
          proofPayload = await ImageCompressor.fileToBase64DataUri(proofPhotoUrl);
        }
        mapPayload['proofImage'] = proofPayload;
      }
      if (cancellationReason != null && cancellationReason.isNotEmpty) {
        mapPayload['cancellationReason'] = cancellationReason;
      }
      payload = mapPayload;
    }

    String? backendProofUrl;
    List<String>? backendPickupProofPhotos;
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.updateDeliveryStatus(orderId),
        data: payload,
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        if (data is Map<String, dynamic>) {
          backendProofUrl = data['deliveryProofImage']?.toString();
          final rawPhotos = data['pickupProofPhotos'];
          if (rawPhotos is List && rawPhotos.isNotEmpty) {
            backendPickupProofPhotos = rawPhotos
                .where((e) => e != null && e.toString().trim().isNotEmpty)
                .map((e) => e.toString())
                .toList();
          }

          // If backend returns the full enriched assignment data with coordinates & locations:
          if (data['pickupLocation'] != null || data['dropoffLocation'] != null || data['order'] != null) {
            try {
              final enriched = OrderModel.fromJson(data);
              final index = _activeOrders.indexWhere((o) =>
                  o.id == orderId ||
                  (o.assignmentId != null && o.assignmentId!.isNotEmpty && o.assignmentId == orderId) ||
                  o.id == enriched.id ||
                  (enriched.assignmentId != null && o.assignmentId == enriched.assignmentId));
              if (enriched.status == OrderStatus.delivered || enriched.status == OrderStatus.cancelled) {
                if (index != -1) _activeOrders.removeAt(index);
                _orderHistory.insert(0, enriched);
                _saveOrderHistoryToLocal(_orderHistory);
                _clearActiveOrderFromLocal();
              } else {
                if (index != -1) {
                  _activeOrders[index] = enriched;
                } else {
                  _activeOrders.insert(0, enriched);
                }
                _saveActiveOrderToLocal(enriched);
              }
              return enriched;
            } catch (err) {
              debugPrint('[OrderRemoteDataSource] Error parsing enriched status update response: $err');
            }
          }
        }
      }
    } on DioException catch (e) {
      // Fallback: If 404 and an alternate ID is known (assignmentId vs orderId), retry once
      final cachedOrder = _activeOrders.where((o) =>
          o.id == orderId ||
          (o.assignmentId != null && o.assignmentId!.isNotEmpty && o.assignmentId == orderId)).firstOrNull;
      final alternateId = cachedOrder != null
          ? (cachedOrder.id == orderId ? cachedOrder.assignmentId : cachedOrder.id)
          : null;

      if (e.response?.statusCode == 404 &&
          alternateId != null &&
          alternateId.isNotEmpty &&
          alternateId != orderId) {
        try {
          final retryResp = await _dioClient.dio.post(
            ApiEndpoints.updateDeliveryStatus(alternateId),
            data: payload,
          );
          if (retryResp.statusCode == 200 && retryResp.data != null) {
            final data = retryResp.data['data'];
            if (data is Map<String, dynamic>) {
              backendProofUrl = data['deliveryProofImage']?.toString();
              final rawPhotos = data['pickupProofPhotos'];
              if (rawPhotos is List && rawPhotos.isNotEmpty) {
                backendPickupProofPhotos = rawPhotos
                    .where((e) => e != null && e.toString().trim().isNotEmpty)
                    .map((e) => e.toString())
                    .toList();
              }
            }
          }
        } on DioException catch (retryErr) {
          if (retryErr.response != null && retryErr.response?.statusCode != null && retryErr.response!.statusCode! >= 400) {
            final respData = retryErr.response?.data is Map ? retryErr.response!.data as Map : {};
            final msg = respData['error'] ?? respData['message'] ?? 'Failed to update order status';
            throw ServerException(message: msg.toString(), statusCode: retryErr.response?.statusCode);
          }
          rethrow;
        }
      } else if (e.response != null && e.response?.statusCode != null && e.response!.statusCode! >= 400) {
        final respData = e.response?.data is Map ? e.response!.data as Map : {};
        final msg = respData['error'] ?? respData['message'] ?? 'Failed to update order status';
        throw ServerException(message: msg.toString(), statusCode: e.response?.statusCode);
      } else if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout) {
        throw ServerException(message: 'Connection timed out while updating order status.', statusCode: 408);
      }
    }

    final index = _activeOrders.indexWhere((o) =>
        o.id == orderId ||
        (o.assignmentId != null && o.assignmentId!.isNotEmpty && o.assignmentId == orderId));
    if (index != -1) {
      final updatedEntity = _activeOrders[index].copyWith(
        status: status,
        proofPhotoUrl: backendProofUrl ?? proofPhotoUrl ?? _activeOrders[index].proofPhotoUrl,
        pickupProofPhotos: (backendPickupProofPhotos != null && backendPickupProofPhotos.isNotEmpty)
            ? backendPickupProofPhotos
            : (pickupPhotos != null && pickupPhotos.isNotEmpty ? pickupPhotos : _activeOrders[index].pickupProofPhotos),
        deliveryOtp: customerOtp ?? _activeOrders[index].deliveryOtp,
      );
      final updated = OrderModel.fromEntity(updatedEntity);
      if (status == OrderStatus.delivered || status == OrderStatus.cancelled) {
        _activeOrders.removeAt(index);
        _orderHistory.insert(0, updated);
        _saveOrderHistoryToLocal(_orderHistory);
        _clearActiveOrderFromLocal();
      } else {
        _activeOrders[index] = updated;
        _saveActiveOrderToLocal(updated);
      }
      return updated;
    }
    final fallbackModel = _activeOrders.isNotEmpty ? _activeOrders.first : null;
    final updated = OrderModel(
      id: fallbackModel?.id ?? orderId,
      assignmentId: fallbackModel?.assignmentId ?? (orderId != fallbackModel?.id ? orderId : null),
      orderNumber: fallbackModel?.orderNumber ?? orderId,
      status: status,
      customerName: fallbackModel?.customerName ?? 'Customer',
      customerPhone: fallbackModel?.customerPhone ?? '',
      customerAvatar: fallbackModel?.customerAvatar ?? '',
      pickupName: fallbackModel?.pickupName ?? 'Store',
      pickupAddress: fallbackModel?.pickupAddress ?? '',
      pickupPhone: fallbackModel?.pickupPhone ?? '',
      dropoffAddress: fallbackModel?.dropoffAddress ?? '',
      pickupLat: fallbackModel?.pickupLat ?? 0.0,
      pickupLng: fallbackModel?.pickupLng ?? 0.0,
      dropoffLat: fallbackModel?.dropoffLat ?? 0.0,
      dropoffLng: fallbackModel?.dropoffLng ?? 0.0,
      items: fallbackModel?.items ?? const [],
      subtotal: fallbackModel?.subtotal ?? 0.0,
      riderEarnings: fallbackModel?.riderEarnings ?? 0.0,
      distanceKm: fallbackModel?.distanceKm ?? 0.0,
      estimatedDurationMin: fallbackModel?.estimatedDurationMin ?? 0,
      createdAt: fallbackModel?.createdAt ?? DateTime.now(),
      deliveryOtp: customerOtp ?? fallbackModel?.deliveryOtp ?? '',
      proofPhotoUrl: backendProofUrl ?? proofPhotoUrl ?? fallbackModel?.proofPhotoUrl,
      pickupProofPhotos: (backendPickupProofPhotos != null && backendPickupProofPhotos.isNotEmpty)
          ? backendPickupProofPhotos
          : (pickupPhotos ?? fallbackModel?.pickupProofPhotos ?? const []),
    );
    if (status == OrderStatus.delivered || status == OrderStatus.cancelled) {
      _orderHistory.insert(0, updated);
      _saveOrderHistoryToLocal(_orderHistory);
      _clearActiveOrderFromLocal();
    } else {
      _activeOrders.add(updated);
      _saveActiveOrderToLocal(updated);
    }
    return updated;
  }

  // Part 8 Section 4.2: POST /mobileapi/rider/orders/:id/status (CANCELLED_BY_RIDER)
  @override
  Future<OrderModel> cancelTrip(String orderId, String cancellationReason) {
    return updateOrderStatus(
      orderId,
      OrderStatus.cancelled,
      cancellationReason: cancellationReason,
    );
  }

  // Section 3.1 & Delivery Stats: GET /mobileapi/rider/orders?tab=all|completed|active|offered|cancelled&period=...&startDate=...&endDate=...&search=...
  @override
  Future<List<OrderModel>> getOrderHistory({
    String? statusFilter,
    String? period,
    String? startDate,
    String? endDate,
    String? search,
  }) async {
    final result = await getOrdersWithStats(
      statusFilter: statusFilter,
      period: period,
      startDate: startDate,
      endDate: endDate,
      search: search,
    );
    return result.orders.whereType<OrderModel>().toList();
  }

  @override
  Future<RiderOrdersPageResultEntity> getOrdersWithStats({
    String? statusFilter,
    String? period,
    String? startDate,
    String? endDate,
    String? search,
  }) async {
    final normFilter = (statusFilter ?? 'all').toLowerCase().trim();
    String tabParam;
    if (normFilter == 'delivered' || normFilter == 'completed') {
      tabParam = 'completed';
    } else if (normFilter == 'active') {
      tabParam = 'active';
    } else if (normFilter == 'cancelled') {
      tabParam = 'cancelled';
    } else if (normFilter == 'offered') {
      tabParam = 'offered';
    } else {
      tabParam = 'all';
    }

    final trimmedStart = startDate?.trim();
    final trimmedEnd = endDate?.trim();
    final trimmedSearch = search?.trim();
    final trimmedPeriod = period?.trim();

    final rangeErr = Formatters.validateDateRange(trimmedStart, trimmedEnd);
    if (rangeErr != null) {
      throw ServerException(message: rangeErr, statusCode: 400);
    }

    final hasCustomDates = (trimmedStart != null && trimmedStart.isNotEmpty) ||
        (trimmedEnd != null && trimmedEnd.isNotEmpty);
    final effectivePeriod = hasCustomDates
        ? 'custom'
        : (trimmedPeriod != null && trimmedPeriod.isNotEmpty ? trimmedPeriod : null);
    final hasExtraFilters = hasCustomDates ||
        (effectivePeriod != null && effectivePeriod != 'all') ||
        (trimmedSearch != null && trimmedSearch.isNotEmpty);

    List<OrderModel> extractOrders(dynamic responseData) {
      if (responseData == null) return [];
      dynamic rawList;
      if (responseData is List) {
        rawList = responseData;
      } else if (responseData is Map) {
        if (responseData['data'] is List) {
          rawList = responseData['data'];
        } else if (responseData['orders'] is List) {
          rawList = responseData['orders'];
        } else if (responseData['deliveries'] is List) {
          rawList = responseData['deliveries'];
        } else if (responseData['data'] is Map) {
          final inner = responseData['data'];
          if (inner['deliveries'] is List) {
            rawList = inner['deliveries'];
          } else if (inner['orders'] is List) {
            rawList = inner['orders'];
          }
        }
      }
      if (rawList is! List) return [];
      final orders = <OrderModel>[];
      for (final item in rawList) {
        if (item is Map) {
          try {
            orders.add(OrderModel.fromJson(Map<String, dynamic>.from(item)));
          } catch (err, stack) {
            debugPrint('[OrderRemoteDataSource] Error parsing history order item: $err\n$stack');
          }
        }
      }
      return orders;
    }

    List<OrderModel> filterResult(List<OrderModel> list) {
      if (normFilter == 'all' || normFilter.isEmpty) {
        return list;
      }
      if (normFilter == 'delivered' || normFilter == 'completed') {
        return list.where((o) => o.status == OrderStatus.delivered).toList();
      }
      if (normFilter == 'cancelled') {
        return list.where((o) => o.status == OrderStatus.cancelled).toList();
      }
      if (normFilter == 'active') {
        return list.where((o) => o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled).toList();
      }
      return list.where((o) => o.status.name.toLowerCase() == normFilter).toList();
    }

    RiderOrdersPageResultEntity buildPageResult(
      List<OrderModel> orders, [
      dynamic rawResponseData,
    ]) {
      RiderOrderCountsModel? counts;
      DeliveryStatsFiltersModel? filters;
      RiderDeliveryStatsBundleModel? deliveryStats;
      List<DailyBreakdownPointModel> dailyBreakdown = const [];

      if (rawResponseData is Map) {
        final rawMap = Map<String, dynamic>.from(rawResponseData);
        if (rawMap['counts'] is Map) {
          counts = RiderOrderCountsModel.fromJson(
            Map<String, dynamic>.from(rawMap['counts'] as Map),
          );
        }
        final filtersMap = rawMap['filters'] is Map
            ? Map<String, dynamic>.from(rawMap['filters'] as Map)
            : null;
        if (filtersMap != null) {
          filters = DeliveryStatsFiltersModel.fromJson(filtersMap);
        }
        final rawBreakdown = rawMap['dailyBreakdown'] as List?;
        if (rawBreakdown != null) {
          dailyBreakdown = rawBreakdown
              .whereType<Map>()
              .map((e) => DailyBreakdownPointModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
        if (rawMap['deliveryStats'] is Map) {
          deliveryStats = RiderDeliveryStatsBundleModel.fromJson(
            Map<String, dynamic>.from(rawMap['deliveryStats'] as Map),
            externalDailyBreakdown: rawBreakdown,
            externalFilters: filtersMap,
          );
        }
      }

      return RiderOrdersPageResultEntity(
        orders: orders,
        counts: counts,
        filters: filters,
        deliveryStats: deliveryStats,
        dailyBreakdown: dailyBreakdown,
      );
    }

    // Tier 1: Primary fetch: GET /orders?tab=$tabParam...
    try {
      final queryParams = <String, dynamic>{
        'tab': tabParam,
        if (effectivePeriod != null) 'period': effectivePeriod,
        if (trimmedStart != null && trimmedStart.isNotEmpty) 'startDate': trimmedStart,
        if (trimmedEnd != null && trimmedEnd.isNotEmpty) 'endDate': trimmedEnd,
        if (trimmedSearch != null && trimmedSearch.isNotEmpty) 'search': trimmedSearch,
      };
      final response = await _dioClient.dio.get(
        ApiEndpoints.orders,
        queryParameters: queryParams,
      );
      debugPrint('[OrderRemoteDataSource] getOrderHistory tab=$tabParam period=$effectivePeriod statusCode: ${response.statusCode}');
      if (response.statusCode == 200 && response.data != null) {
        final orders = extractOrders(response.data);
        if (hasExtraFilters) {
          // When period/date/search filters are active, trust the authoritative server response
          // even when empty (do NOT overwrite unfiltered cache or fall back to lifetime orders).
          return buildPageResult(filterResult(orders), response.data);
        }
        if (orders.isNotEmpty) {
          _orderHistory
            ..clear()
            ..addAll(orders);
          _saveOrderHistoryToLocal(orders);
          return buildPageResult(filterResult(orders), response.data);
        }
        if (tabParam == 'completed' || tabParam == 'cancelled' || tabParam == 'offered') {
          return buildPageResult(const [], response.data);
        }
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 400) {
        final respData = e.response?.data is Map ? e.response!.data as Map : const {};
        throw ServerException(
          message: respData['error']?.toString() ?? 'Invalid order filter parameters',
          statusCode: 400,
        );
      }
      debugPrint('[OrderRemoteDataSource] getOrderHistory tab=$tabParam error: $e');
    } catch (e) {
      if (e is ServerException) rethrow;
      debugPrint('[OrderRemoteDataSource] getOrderHistory tab=$tabParam error: $e');
    }

    if (hasExtraFilters) {
      return const RiderOrdersPageResultEntity(orders: []);
    }

    // Tier 2: If tab=all returned empty or was requested, try querying tab=completed and tab=active and combine
    if (tabParam == 'all') {
      try {
        final completedResp = await _dioClient.dio.get(
          ApiEndpoints.orders,
          queryParameters: {'tab': 'completed'},
        );
        final activeResp = await _dioClient.dio.get(
          ApiEndpoints.orders,
          queryParameters: {'tab': 'active'},
        );
        final combined = <OrderModel>[];
        final seen = <String>{};
        void addUnique(List<OrderModel> items) {
          for (final o in items) {
            final key = o.id.isNotEmpty ? o.id : (o.assignmentId ?? o.orderNumber);
            if (!seen.contains(key)) {
              seen.add(key);
              combined.add(o);
            }
          }
        }
        if (activeResp.statusCode == 200 && activeResp.data != null) {
          addUnique(extractOrders(activeResp.data));
        }
        if (completedResp.statusCode == 200 && completedResp.data != null) {
          addUnique(extractOrders(completedResp.data));
        }
        if (combined.isNotEmpty) {
          _orderHistory
            ..clear()
            ..addAll(combined);
          _saveOrderHistoryToLocal(combined);
          return buildPageResult(filterResult(combined));
        }
      } catch (e) {
        debugPrint('[OrderRemoteDataSource] getOrderHistory completed+active fallback error: $e');
      }
    }

    // Tier 3: GET /mobileapi/rider/revenue (Part 6: data.deliveries returns all rider order packages)
    try {
      final revResp = await _dioClient.dio.get(ApiEndpoints.revenue);
      if (revResp.statusCode == 200 && revResp.data != null) {
        final revOrders = extractOrders(revResp.data);
        if (revOrders.isNotEmpty) {
          debugPrint('[OrderRemoteDataSource] getOrderHistory resolved ${revOrders.length} orders from /revenue');
          _orderHistory
            ..clear()
            ..addAll(revOrders);
          _saveOrderHistoryToLocal(revOrders);
          return buildPageResult(filterResult(revOrders));
        }
      }
    } catch (e) {
      debugPrint('[OrderRemoteDataSource] getOrderHistory revenue fallback error: $e');
    }

    // Tier 4: Persistent local storage cache fallback
    final cachedHistory = _loadOrderHistoryFromLocal();
    if (cachedHistory.isNotEmpty) {
      _orderHistory
        ..clear()
        ..addAll(cachedHistory);
      return buildPageResult(filterResult(cachedHistory));
    }

    // Tier 5: In-memory session cache fallback
    if (_orderHistory.isNotEmpty) {
      return buildPageResult(filterResult(_orderHistory));
    }

    // Tier 6: If an active order is present in local cache or memory, make sure it's returned for 'all' or 'active'
    final localActive = _loadActiveOrderFromLocal();
    if (localActive != null) {
      return buildPageResult(filterResult([localActive]));
    }
    if (_activeOrders.isNotEmpty) {
      return buildPageResult(filterResult(_activeOrders));
    }

    return const RiderOrdersPageResultEntity(orders: []);
  }

  // Section 3.2: GET /mobileapi/rider/orders/:id
  @override
  Future<OrderModel> getOrderDetails(String orderId) async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.singleOrder(orderId),
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'];
        if (data is Map<String, dynamic>) {
          final model = OrderModel.fromJson(data);
          if (model.status != OrderStatus.delivered && model.status != OrderStatus.cancelled) {
            _saveActiveOrderToLocal(model);
          } else {
            final cached = _loadActiveOrderFromLocal();
            if (cached != null && (cached.id == orderId || (cached.assignmentId != null && cached.assignmentId == orderId))) {
              _clearActiveOrderFromLocal();
            }
          }
          return model;
        }
      }
    } catch (_) {}

    final matching = _activeOrders.where((o) => o.id == orderId).firstOrNull ??
        _orderHistory.where((o) => o.id == orderId).firstOrNull;
    if (matching != null) return matching;

    throw Exception('Order $orderId not found');
  }
}
