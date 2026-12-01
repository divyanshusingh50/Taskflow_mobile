import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/api_exception.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/notifications/data/models/notification_model.dart';

abstract class NotificationsRepository {
  Future<PaginatedResponse<NotificationModel>> getNotifications({
    required String recipientId,
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    bool? isRead,
  });

  Future<int> getUnreadCount({required String recipientId});
  Future<NotificationModel> markAsRead(String id, {String? recipientId});
  Future<int> markAllAsRead({required String recipientId});
}

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<PaginatedResponse<NotificationModel>> getNotifications({
    required String recipientId,
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    bool? isRead,
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.notifications,
        queryParameters: {
          'recipientId': recipientId,
          'page': page,
          'limit': limit,
          'isRead': ?isRead,
        },
      );
      return ApiResponseParser.extractPaginated(
        response.data,
        NotificationModel.fromJson,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        throw const NotFoundFailure(
          'Notifications endpoint is not mounted on the backend yet.',
        );
      }
      throw Failure.fromException(e);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<int> getUnreadCount({required String recipientId}) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.unreadNotificationCount,
        queryParameters: {'recipientId': recipientId},
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) {
          if (data is int) return data;
          if (data is Map) {
            return safeInt(data['unreadCount'] ?? data['count']);
          }
          return 0;
        },
      );
    } on ApiException catch (e) {
      // Notification router may not be mounted in server.js yet.
      if (e.statusCode == 404) return 0;
      throw Failure.fromException(e);
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<NotificationModel> markAsRead(
    String id, {
    String? recipientId,
  }) async {
    try {
      final response = await _dioClient.put(
        ApiEndpoints.markNotificationRead(id),
        data: {
          'recipientId': ?recipientId,
        },
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => NotificationModel.fromJson(safeMap(data)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<int> markAllAsRead({required String recipientId}) async {
    try {
      final response = await _dioClient.put(
        ApiEndpoints.markAllNotificationsRead,
        data: {'recipientId': recipientId},
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) {
          if (data is Map) {
            return safeInt(data['updatedCount']);
          }
          return 0;
        },
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
