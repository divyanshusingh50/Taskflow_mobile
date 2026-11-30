import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

part 'notification_model.g.dart';

@JsonSerializable()
@NotificationTypeConverter()
class NotificationModel extends Equatable {
  const NotificationModel({
    required this.id,
    this.sender,
    this.taskId,
    this.projectId,
    this.type = NotificationType.unknown,
    required this.message,
    this.isRead = false,
    required this.createdAt,
  });

  @JsonKey(name: '_id')
  final String id;
  final UserSummaryModel? sender;
  @JsonKey(name: 'task', readValue: readObjectId)
  final String? taskId;
  @JsonKey(name: 'project', readValue: readObjectId)
  final String? projectId;
  final NotificationType type;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      sender: sender,
      taskId: taskId,
      projectId: projectId,
      type: type,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      _$NotificationModelFromJson(json);

  Map<String, dynamic> toJson() => _$NotificationModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        sender,
        taskId,
        projectId,
        type,
        message,
        isRead,
        createdAt,
      ];
}
