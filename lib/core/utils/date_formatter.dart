import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _shortDate = DateFormat('MMM d, yyyy');
  static final DateFormat _shortDateTime = DateFormat('MMM d, yyyy • h:mm a');
  static final DateFormat _timeOnly = DateFormat('h:mm a');
  static final DateFormat _monthDay = DateFormat('MMM d');

  static String formatDate(DateTime? date) {
    if (date == null) return 'No date';
    return _shortDate.format(date.toLocal());
  }

  static String formatDateTime(DateTime? date) {
    if (date == null) return '';
    return _shortDateTime.format(date.toLocal());
  }

  static String formatMonthDay(DateTime date) {
    return _monthDay.format(date.toLocal());
  }

  static String formatRelativeDayGroup(DateTime date) {
    final local = date.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(local.year, local.month, local.day);
    if (target == today) return 'Today';
    if (target == yesterday) return 'Yesterday';
    return 'Earlier';
  }

  static String formatActivityDayHeader(DateTime date) {
    final local = date.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(local.year, local.month, local.day);
    if (target == today) return 'Today';
    if (target == yesterday) return 'Yesterday';
    return _shortDate.format(local);
  }

  static String formatTimeAgo(DateTime date) {
    final local = date.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return _shortDate.format(local);
  }

  static String formatTime(DateTime date) {
    return _timeOnly.format(date.toLocal());
  }
}
