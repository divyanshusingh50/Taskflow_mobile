class AppConstants {
  AppConstants._();

  static const String appName = 'TaskFlow';
  static const int defaultPage = 1;
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);

  // Validation constraints aligned with specification Section 3 & 11
  static const int minNameLength = 2;
  static const int maxNameLength = 80;
  static const int minProjectNameLength = 2;
  static const int maxProjectNameLength = 100;
  static const int minTaskTitleLength = 2;
  static const int maxTaskTitleLength = 160;
  static const int minPasswordLength = 8;
  static const int maxCommentLength = 2000;

  static const List<String> projectColorSwatches = [
    '#4F46E5', // Indigo (Primary)
    '#F59E0B', // Amber
    '#10B981', // Emerald
    '#EF4444', // Coral Red
    '#8B5CF6', // Violet
    '#06B6D4', // Cyan
    '#3B82F6', // Blue
    '#6B7280', // Slate
  ];
}
