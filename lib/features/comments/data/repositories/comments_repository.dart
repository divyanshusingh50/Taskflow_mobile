import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/comments/data/models/comment_model.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';

abstract class CommentsRepository {
  Future<PaginatedResponse<CommentModel>> getComments(
    String taskId, {
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
  });

  Future<CommentModel> addComment({
    required String taskId,
    required String userId,
    required String message,
  });
}

class CommentsRepositoryImpl implements CommentsRepository {
  CommentsRepositoryImpl({
    required DioClient dioClient,
    required ProfileRepository profileRepository,
  })  : _dioClient = dioClient,
        _profileRepository = profileRepository;

  final DioClient _dioClient;
  final ProfileRepository _profileRepository;

  Future<Map<String, UserSummaryModel>> _loadUserMap() async {
    try {
      final users = await _profileRepository.getAllUsers();
      return {for (final u in users) u.id: u.toSummary()};
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<PaginatedResponse<CommentModel>> getComments(
    String taskId, {
    int page = AppConstants.defaultPage,
    int limit = AppConstants.defaultPageSize,
  }) async {
    try {
      final response = await _dioClient.get(ApiEndpoints.taskComments(taskId));
      final parsed = ApiResponseParser.extractPaginated(
        response.data,
        CommentModel.fromJson,
      );
      final userMap = await _loadUserMap();
      // API_GUIDE.md note: GET /api/comments/:id/comments currently returns all comments; filter by taskId.
      final filtered = parsed.items
          .where((c) => c.taskId == taskId)
          .map((c) {
            final resolvedUser = userMap[c.user.id];
            return resolvedUser != null ? c.copyWith(user: resolvedUser) : c;
          })
          .toList();
      return PaginatedResponse(
        items: filtered,
        meta: PaginationMeta(
          page: 1,
          limit: filtered.isEmpty ? limit : filtered.length,
          total: filtered.length,
          totalPages: filtered.isEmpty ? 0 : 1,
        ),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<CommentModel> addComment({
    required String taskId,
    required String userId,
    required String message,
  }) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.taskComments(taskId),
        data: CreateCommentRequest(
          task: taskId,
          user: userId,
          message: message.trim(),
        ).toJson(),
      );
      final created = ApiResponseParser.extractData(
        response.data,
        (data) => CommentModel.fromJson(safeMap(data)),
      );
      final userMap = await _loadUserMap();
      final resolvedUser = userMap[created.user.id];
      return resolvedUser != null ? created.copyWith(user: resolvedUser) : created;
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
