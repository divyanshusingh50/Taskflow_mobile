class RoutePaths {
  RoutePaths._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String registerOrganisation = '/register-organisation';
  static const String forgotPassword = '/forgot-password';

  static const String dashboard = '/dashboard';
  static const String analytics = '/dashboard/analytics';

  static const String projects = '/projects';
  static const String createProject = '/projects/create';
  static String projectDetails(String id) => '/projects/$id';
  static String editProject(String id) => '/projects/$id/edit';
  static String projectMembers(String id) => '/projects/$id/members';

  static const String tasks = '/tasks';
  static const String createTask = '/tasks/create';
  static String taskDetails(String id) => '/tasks/$id';
  static String editTask(String id) => '/tasks/$id/edit';
  static String kanbanBoard({String? projectId}) =>
      projectId == null ? '/tasks/board' : '/tasks/board?projectId=$projectId';

  static const String notifications = '/notifications';
  static const String activity = '/activity';
  static const String profile = '/profile';
  static const String settings = '/settings';
}
