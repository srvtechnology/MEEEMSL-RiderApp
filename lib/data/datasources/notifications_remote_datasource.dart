import 'package:dio/dio.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/error/exceptions.dart';
import '../../core/network/dio_client.dart';
import '../models/notification_model.dart';

abstract class NotificationsRemoteDataSource {
  Future<NotificationInboxModel> getNotifications({int limit = 30});
  Future<int> markAsRead({String? id, bool markAll = false});
  Future<NotificationUnreadCountModel> getUnreadCount();
}

class NotificationsRemoteDataSourceImpl implements NotificationsRemoteDataSource {
  final DioClient _dioClient;

  NotificationsRemoteDataSourceImpl(this._dioClient);

  @override
  Future<NotificationInboxModel> getNotifications({int limit = 30}) async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.v1NotificationsUrl,
        queryParameters: {'limit': limit.clamp(1, 100)},
      );
      if (response.data is Map<String, dynamic>) {
        return NotificationInboxModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw const ServerException(message: 'Invalid notifications response');
    } on DioException catch (e) {
      final respData = e.response?.data;
      final msg = (respData is Map ? (respData['error'] ?? respData['message']) : null) ??
          'Failed to load notifications';
      throw ServerException(message: msg.toString(), statusCode: e.response?.statusCode);
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: e.toString());
    }
  }

  @override
  Future<int> markAsRead({String? id, bool markAll = false}) async {
    try {
      final payload = markAll
          ? <String, dynamic>{'markAll': true}
          : <String, dynamic>{'id': id};
      final response = await _dioClient.dio.post(
        ApiEndpoints.v1NotificationsUrl,
        data: payload,
      );
      if (response.data is Map<String, dynamic>) {
        final data = response.data['data'];
        if (data is Map<String, dynamic>) {
          return (data['unread_count'] as num?)?.toInt() ??
              (data['unreadCount'] as num?)?.toInt() ??
              0;
        }
      }
      return 0;
    } on DioException catch (e) {
      final respData = e.response?.data;
      final msg = (respData is Map ? (respData['error'] ?? respData['message']) : null) ??
          'Failed to update notification status';
      throw ServerException(message: msg.toString(), statusCode: e.response?.statusCode);
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: e.toString());
    }
  }

  @override
  Future<NotificationUnreadCountModel> getUnreadCount() async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.v1NotificationsUnreadCountUrl,
      );
      if (response.data is Map<String, dynamic>) {
        return NotificationUnreadCountModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw const ServerException(message: 'Invalid unread count response');
    } on DioException catch (e) {
      final respData = e.response?.data;
      final msg = (respData is Map ? (respData['error'] ?? respData['message']) : null) ??
          'Failed to load unread notification count';
      throw ServerException(message: msg.toString(), statusCode: e.response?.statusCode);
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: e.toString());
    }
  }
}
