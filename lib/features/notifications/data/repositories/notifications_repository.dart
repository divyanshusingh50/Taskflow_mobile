import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/notifications/data/models/notification_model.dart';

abstract class NotificationsRepository {
  Future<PaginatedResponse<NotificationModel>> getNotifications({
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    bool? isRead,
  });

  Future<int> getUnreadCount();
  Future<NotificationModel> markAsRead(String id);
  Future<void> markAllAsRead();
}

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<PaginatedResponse<NotificationModel>> getNotifications({
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
    bool? isRead,
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.notifications,
        queryParameters: {
          'page': page,
          'limit': limit,
          'isRead': ?isRead,
        },
      );
      return ApiResponseParser.extractPaginated(
        response.data,
        NotificationModel.fromJson,
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<int> getUnreadCount() async {
    try {
      final response =
          await _dioClient.get(ApiEndpoints.unreadNotificationCount);
      return ApiResponseParser.extractData(
        response.data,
        (data) {
          if (data is int) return data;
          if (data is Map) {
            final count = data['unreadCount'] ?? data['count'] ?? 0;
            if (count is int) return count;
            if (count is num) return count.toInt();
          }
          return 0;
        },
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<NotificationModel> markAsRead(String id) async {
    try {
      final response =
          await _dioClient.patch(ApiEndpoints.markNotificationRead(id));
      return ApiResponseParser.extractData(
        response.data,
        (data) =>
            NotificationModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      final response =
          await _dioClient.patch(ApiEndpoints.markAllNotificationsRead);
      if (response.data is Map) {
        ApiResponseParser.ensureSuccess(ApiResponseParser.asMap(response.data));
      }
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
