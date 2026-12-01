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

  /// Root server origin (without `/api`) for health endpoints `/` and `/health`.
  static String get serverOrigin {
    final url = baseUrl.trim();
    if (url.endsWith('/api')) {
      return url.substring(0, url.length - 4);
    }
    if (url.endsWith('/api/')) {
      return url.substring(0, url.length - 5);
    }
    return url;
  }

  // Health Check (root-mounted in server.js)
  static String get rootWelcome => '$serverOrigin/';
  static String get health => '$serverOrigin/health';

  // Auth (/api/auth)
  static const String signup = '/auth/signup';
  static const String login = '/auth/login';
  static const String me = '/auth/me';
  static const String logout = '/auth/logout';

  static const Set<String> publicEndpoints = {
    signup,
    login,
    '/',
    '/health',
  };

  // Users (/api/user — singular)
  static const String users = '/user';
  static String userById(String uid) => '/user/$uid';

  // Projects (/api/projects)
  static const String projects = '/projects';
  static String projectById(String id) => '/projects/$id';
  static String projectMembers(String id) => '/projects/$id/members';
  static String projectMember(String projectId, String userId) =>
      '/projects/$projectId/members/$userId';

  // Tasks (/api/tasks)
  static const String tasks = '/tasks';
  static String taskById(String id) => '/tasks/$id';

  // Comments (/api/comments/:id/comments)
  static String taskComments(String taskId) => '/comments/$taskId/comments';

  // Notifications (/api/notifications — note: uses PUT and unreadcount)
  static const String notifications = '/notifications';
  static const String unreadNotificationCount = '/notifications/unreadcount';
  static String markNotificationRead(String id) => '/notifications/$id/read';
  static const String markAllNotificationsRead =
      '/notifications/mark-all-read';

  // Activity (/api/activity)
  static const String activity = '/activity';
  static String projectActivity(String projectId) =>
      '/activity/project/$projectId';
  static String taskActivity(String taskId) => '/activity/task/$taskId';

  // Dashboard (optional / client-aggregated fallback if unmounted)
  static const String dashboardSummary = '/dashboard/summary';
  static const String dashboardTrends = '/dashboard/trends';
}
