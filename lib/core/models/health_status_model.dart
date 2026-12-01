import 'package:equatable/equatable.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';

class HealthStatusModel extends Equatable {
  const HealthStatusModel({
    required this.message,
    required this.status,
    required this.checkedAt,
  });

  final String message;
  final bool status;
  final DateTime checkedAt;

  factory HealthStatusModel.fromJson(Map<String, dynamic> json) {
    return HealthStatusModel(
      message: safeString(json['message'], 'Taskflow server is running'),
      status: safeBool(json['status'], true),
      checkedAt: DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [message, status, checkedAt];
}
