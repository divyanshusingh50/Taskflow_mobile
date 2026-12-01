import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';

part 'notification_model.g.dart';

@JsonSerializable(createFactory: false)
@NotificationTypeConverter()
class NotificationModel extends Equatable {
  const NotificationModel({
    required this.id,
    this.recipient,
    this.userId = '',
    this.organisationId = '',
    this.sender,
    this.taskId,
    this.taskRef,
    this.projectId,
    this.projectSummary,
    this.type = NotificationType.unknown,
    required this.message,
    this.isRead = false,
    this.readAt,
    required this.createdAt,
    this.updatedAt,
  });

  @JsonKey(name: '_id')
  final String id;
  final UserSummaryModel? recipient;
  final String userId;
  final String organisationId;
  final UserSummaryModel? sender;
  @JsonKey(name: 'task')
  final String? taskId;
  @JsonKey(includeToJson: false)
  final TaskRefModel? taskRef;
  @JsonKey(name: 'project')
  final String? projectId;
  @JsonKey(includeToJson: false)
  final ProjectSummaryModel? projectSummary;
  final NotificationType type;
  final String message;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;
  final DateTime? updatedAt;

  NotificationModel copyWith({
    bool? isRead,
    DateTime? readAt,
  }) {
    return NotificationModel(
      id: id,
      recipient: recipient,
      userId: userId,
      organisationId: organisationId,
      sender: sender,
      taskId: taskId,
      taskRef: taskRef,
      projectId: projectId,
      projectSummary: projectSummary,
      type: type,
      message: message,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawTask = json['task'];
    final rawProject = json['project'];
    final recipientId = readRefId(json['recipient']) ?? '';
    return NotificationModel(
      id: readEntityId(json),
      recipient: json['recipient'] == null
          ? null
          : UserSummaryModel.fromDynamic(json['recipient']),
      userId: safeString(json['userId'], recipientId),
      organisationId: readRefId(json['organisationId']) ?? '',
      sender: json['sender'] == null
          ? null
          : UserSummaryModel.fromDynamic(json['sender']),
      taskId: readRefId(rawTask),
      taskRef: rawTask is Map ? TaskRefModel.fromDynamic(rawTask) : null,
      projectId: readRefId(rawProject),
      projectSummary:
          rawProject is Map ? ProjectSummaryModel.fromDynamic(rawProject) : null,
      type: NotificationType.fromJsonValue(json['type']),
      message: safeString(json['message']),
      isRead: safeBool(json['isRead'], false),
      readAt: safeNullableDateTime(json['readAt']),
      createdAt: safeDateTime(json['createdAt']),
      updatedAt: safeNullableDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => _$NotificationModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        recipient,
        userId,
        organisationId,
        sender,
        taskId,
        taskRef,
        projectId,
        projectSummary,
        type,
        message,
        isRead,
        readAt,
        createdAt,
        updatedAt,
      ];
}
