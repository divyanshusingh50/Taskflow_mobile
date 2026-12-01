import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';

part 'activity_log_model.g.dart';

@JsonSerializable(createFactory: false)
@ActivityActionConverter()
@ActivityEntityTypeConverter()
class ActivityLogModel extends Equatable {
  const ActivityLogModel({
    required this.id,
    required this.user,
    this.userId = '',
    this.organisationId = '',
    this.projectId,
    this.projectSummary,
    this.taskId,
    this.taskRef,
    this.action = ActivityAction.unknown,
    this.entityType,
    required this.description,
    this.metadata = const {},
    required this.createdAt,
    this.updatedAt,
  });

  @JsonKey(name: '_id')
  final String id;
  final UserSummaryModel user;
  final String userId;
  final String organisationId;
  @JsonKey(name: 'project')
  final String? projectId;
  @JsonKey(includeToJson: false)
  final ProjectSummaryModel? projectSummary;
  @JsonKey(name: 'task')
  final String? taskId;
  @JsonKey(includeToJson: false)
  final TaskRefModel? taskRef;
  final ActivityAction action;
  final ActivityEntityType? entityType;
  final String description;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final DateTime? updatedAt;

  factory ActivityLogModel.fromJson(Map<String, dynamic> json) {
    final rawProject = json['project'];
    final rawTask = json['task'];
    final parsedUser = UserSummaryModel.fromDynamic(json['user']);
    return ActivityLogModel(
      id: readEntityId(json),
      user: parsedUser,
      userId: safeString(json['userId'], parsedUser.id),
      organisationId: readRefId(json['organisationId']) ?? '',
      projectId: readRefId(rawProject),
      projectSummary:
          rawProject is Map ? ProjectSummaryModel.fromDynamic(rawProject) : null,
      taskId: readRefId(rawTask),
      taskRef: rawTask is Map ? TaskRefModel.fromDynamic(rawTask) : null,
      action: ActivityAction.fromJsonValue(json['action']),
      entityType: json['entityType'] == null
          ? null
          : ActivityEntityType.fromJsonValue(json['entityType']),
      description: safeString(json['description']),
      metadata: safeMap(json['metadata']),
      createdAt: safeDateTime(json['createdAt']),
      updatedAt: safeNullableDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => _$ActivityLogModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        user,
        userId,
        organisationId,
        projectId,
        projectSummary,
        taskId,
        taskRef,
        action,
        entityType,
        description,
        metadata,
        createdAt,
        updatedAt,
      ];
}

@JsonSerializable()
@ActivityActionConverter()
@ActivityEntityTypeConverter()
class CreateActivityRequest {
  const CreateActivityRequest({
    required this.action,
    required this.description,
    this.project,
    this.task,
    this.entityType,
    this.metadata,
  });

  final ActivityAction action;
  final String description;
  final String? project;
  final String? task;
  final ActivityEntityType? entityType;
  final Map<String, dynamic>? metadata;

  factory CreateActivityRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateActivityRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CreateActivityRequestToJson(this);
}
