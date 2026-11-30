import 'package:flutter/foundation.dart';

class ApiEndpoints {
  ApiEndpoints._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'https://scion-matrix-emerald.ngrok-free.dev/api';
    }
    return 'https://scion-matrix-emerald.ngrok-free.dev/api';
  }

  // Auth
  static const String register = '/auth/signup';
  static const String login = '/auth/login';
  static const String me = '/auth/me';
  static const String logout = '/auth/logout';
  static const String forgotPassword = '/auth/forgot-password';

  static const Set<String> publicEndpoints = {
    register,
    login,
    forgotPassword,
  };

  // Users & Profile
  static const String userProfile = '/users/profile';
  static const String changePassword = '/users/change-password';
  static const String searchUsers = '/users/search';

  // Projects
  static const String projects = '/projects';
  static String projectById(String id) => '/projects/$id';
  static String archiveProject(String id) => '/projects/$id/archive';
  static String projectMembers(String id) => '/projects/$id/members';
  static String projectMember(String projectId, String userId) =>
      '/projects/$projectId/members/$userId';

  // Tasks
  static const String tasks = '/tasks';
  static String taskById(String id) => '/tasks/$id';
  static String taskStatus(String id) => '/tasks/$id/status';
  static String taskAssign(String id) => '/tasks/$id/assign';

  // Comments
  static String taskComments(String taskId) => '/tasks/$taskId/comments';
  static String commentById(String commentId) => '/comments/$commentId';

  // Notifications
  static const String notifications = '/notifications';
  static const String unreadNotificationCount = '/notifications/unread-count';
  static String markNotificationRead(String id) => '/notifications/$id/read';
  static const String markAllNotificationsRead = '/notifications/read-all';

  // Activity
  static const String activity = '/activity';

  // Dashboard
  static const String dashboardSummary = '/dashboard/summary';
  static const String dashboardTrends = '/dashboard/trends';
}
