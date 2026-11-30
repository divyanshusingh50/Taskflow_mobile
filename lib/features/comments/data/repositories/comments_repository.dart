import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/comments/data/models/comment_model.dart';

abstract class CommentsRepository {
  Future<PaginatedResponse<CommentModel>> getComments(
    String taskId, {
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
  });

  Future<CommentModel> addComment(String taskId, String message);
  Future<CommentModel> updateComment(String commentId, String message);
  Future<void> deleteComment(String commentId);
}

class CommentsRepositoryImpl implements CommentsRepository {
  CommentsRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<PaginatedResponse<CommentModel>> getComments(
    String taskId, {
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.taskComments(taskId),
        queryParameters: {'page': page, 'limit': limit},
      );
      return ApiResponseParser.extractPaginated(
        response.data,
        CommentModel.fromJson,
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<CommentModel> addComment(String taskId, String message) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.taskComments(taskId),
        data: CreateCommentRequest(message: message.trim()).toJson(),
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => CommentModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<CommentModel> updateComment(String commentId, String message) async {
    try {
      final response = await _dioClient.put(
        ApiEndpoints.commentById(commentId),
        data: CreateCommentRequest(message: message.trim()).toJson(),
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => CommentModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<void> deleteComment(String commentId) async {
    try {
      final response = await _dioClient.delete(
        ApiEndpoints.commentById(commentId),
      );
      if (response.statusCode != 204 && response.data is Map) {
        ApiResponseParser.ensureSuccess(ApiResponseParser.asMap(response.data));
      }
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
