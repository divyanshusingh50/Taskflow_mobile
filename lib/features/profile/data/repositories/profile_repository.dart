import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

abstract class ProfileRepository {
  Future<UserModel> getProfile();
  Future<UserModel> updateProfile({
    required String uid,
    required String name,
    String? profileImage,
  });
  Future<List<UserModel>> getAllUsers({
    bool forceRefresh = false,
    String? search,
  });
  void clearCache();
  Future<UserModel> createUser({
    required String name,
    required String email,
    required String password,
    String role = 'user',
  });
  Future<List<UserSummaryModel>> searchUsers({
    required String query,
    String? projectId,
    String? excludeUserId,
    Set<String> excludeUserIds = const {},
  });
}

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;
  List<UserModel>? _cachedUsers;

  @override
  Future<UserModel> getProfile() async {
    try {
      final response = await _dioClient.get(ApiEndpoints.me);
      return ApiResponseParser.extractData(
        response.data,
        (data) {
          final map = safeMap(data);
          final userMap = map['user'] is Map ? safeMap(map['user']) : map;
          return UserModel.fromJson(userMap);
        },
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<UserModel> updateProfile({
    required String uid,
    required String name,
    String? profileImage,
  }) async {
    try {
      final response = await _dioClient.put(
        ApiEndpoints.userById(uid),
        data: {
          'name': name.trim(),
          'profileImage': ?profileImage,
        },
      );
      final updated = ApiResponseParser.extractData(
        response.data,
        (data) => UserModel.fromJson(safeMap(data)),
      );
      _cachedUsers = null;
      return updated;
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  void clearCache() {
    _cachedUsers = null;
  }

  @override
  Future<List<UserModel>> getAllUsers({
    bool forceRefresh = false,
    String? search,
  }) async {
    final trimmedSearch = search?.trim();
    final hasSearch = trimmedSearch != null && trimmedSearch.isNotEmpty;
    if (!hasSearch && !forceRefresh && _cachedUsers != null) {
      return _cachedUsers!;
    }
    try {
      final response = await _dioClient.get(
        ApiEndpoints.users,
        queryParameters: hasSearch ? {'search': trimmedSearch} : null,
      );
      final users = ApiResponseParser.extractData(
        response.data,
        (data) => (data as List)
            .whereType<Map>()
            .map((e) => UserModel.fromJson(safeMap(e)))
            .toList(),
      );
      if (!hasSearch) {
        _cachedUsers = users;
      }
      return users;
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<UserModel> createUser({
    required String name,
    required String email,
    required String password,
    String role = 'user',
  }) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.users,
        data: {
          'name': name.trim(),
          'email': email.trim().toLowerCase(),
          'password': password,
          'role': role,
        },
      );
      _cachedUsers = null;
      return ApiResponseParser.extractData(
        response.data,
        (data) => UserModel.fromJson(safeMap(data)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<List<UserSummaryModel>> searchUsers({
    required String query,
    String? projectId,
    String? excludeUserId,
    Set<String> excludeUserIds = const {},
  }) async {
    final normalized = query.trim().toLowerCase();
    final users = await getAllUsers(
      forceRefresh: true,
      search: normalized.isEmpty ? null : query.trim(),
    );
    return users
        .where((u) {
          if (!u.isActive) return false;
          if (excludeUserId != null && u.id == excludeUserId) return false;
          if (excludeUserIds.contains(u.id)) return false;
          if (normalized.isEmpty) return true;
          return u.name.toLowerCase().contains(normalized) ||
              u.email.toLowerCase().contains(normalized);
        })
        .map((u) => u.toSummary())
        .toList();
  }
}
