import 'package:taskflow_mobile/core/constants/app_constants.dart';

class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? requiredField(String? value, {String label = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? name(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Name is required';
    if (trimmed.length < AppConstants.minNameLength ||
        trimmed.length > AppConstants.maxNameLength) {
      return 'Name must be between ${AppConstants.minNameLength} and ${AppConstants.maxNameLength} characters';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < AppConstants.minPasswordLength) {
      return 'Password must be at least ${AppConstants.minPasswordLength} characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != original) return 'Passwords do not match';
    return null;
  }

  static String? projectName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Project name is required';
    if (trimmed.length < AppConstants.minProjectNameLength ||
        trimmed.length > AppConstants.maxProjectNameLength) {
      return 'Project name must be ${AppConstants.minProjectNameLength}–${AppConstants.maxProjectNameLength} characters';
    }
    return null;
  }

  static String? taskTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Task title is required';
    if (trimmed.length < AppConstants.minTaskTitleLength ||
        trimmed.length > AppConstants.maxTaskTitleLength) {
      return 'Task title must be ${AppConstants.minTaskTitleLength}–${AppConstants.maxTaskTitleLength} characters';
    }
    return null;
  }

  static String? commentMessage(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Comment cannot be empty';
    if (trimmed.length > AppConstants.maxCommentLength) {
      return 'Comment cannot exceed ${AppConstants.maxCommentLength} characters';
    }
    return null;
  }
}
