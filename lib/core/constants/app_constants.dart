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
    '#334155', // Slate Primary
    '#0F172A', // Slate Dark
    '#475569', // Slate Secondary
    '#10B981', // Emerald
    '#F59E0B', // Amber
    '#EF4444', // Coral Red
    '#3B82F6', // Blue
    '#94A3B8', // Slate Muted
  ];
}
