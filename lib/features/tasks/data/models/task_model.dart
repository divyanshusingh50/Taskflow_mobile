import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';

part 'task_model.g.dart';

@JsonSerializable(createFactory: false)
@TaskStatusConverter()
class TaskRefModel extends Equatable {
  const TaskRefModel({
    required this.id,
    required this.title,
    this.status = TaskStatus.todo,
  });

  @JsonKey(name: '_id')
  final String id;
  final String title;
  final TaskStatus status;

  factory TaskRefModel.fromJson(Map<String, dynamic> json) {
    return TaskRefModel(
      id: readEntityId(json),
      title: safeString(json['title'], 'Task'),
      status: json['status'] == null
          ? TaskStatus.todo
          : TaskStatus.fromJsonValue(json['status']),
    );
  }

  static TaskRefModel? fromDynamic(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      if (value.isEmpty) return null;
      return TaskRefModel(id: value, title: 'Task');
    }
    if (value is Map) {
      return TaskRefModel.fromJson(safeMap(value));
    }
    return null;
  }

  Map<String, dynamic> toJson() => _$TaskRefModelToJson(this);

  @override
  List<Object?> get props => [id, title, status];
}

@JsonSerializable(createFactory: false)
@TaskStatusConverter()
@TaskPriorityConverter()
class TaskModel extends Equatable {
  const TaskModel({
    required this.id,
    required this.title,
    this.description,
    required this.project,
    this.organisationId = '',
    this.organisationName,
    required this.createdBy,
    this.assignedTo,
    this.status = TaskStatus.todo,
    this.priority = TaskPriority.medium,
    this.dueDate,
    this.completedAt,
    this.tags = const [],
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  @JsonKey(name: '_id')
  final String id;
  final String title;
  final String? description;
  final ProjectSummaryModel project;
  final String organisationId;
  final String? organisationName;
  final UserSummaryModel createdBy;
  final UserSummaryModel? assignedTo;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final List<String> tags;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOverdue =>
      dueDate != null &&
      status != TaskStatus.completed &&
      dueDate!.toLocal().isBefore(DateTime.now());

  TaskModel copyWith({
    ProjectSummaryModel? project,
    UserSummaryModel? createdBy,
    TaskStatus? status,
    UserSummaryModel? assignedTo,
    bool clearAssignedTo = false,
    DateTime? completedAt,
  }) {
    return TaskModel(
      id: id,
      title: title,
      description: description,
      project: project ?? this.project,
      organisationId: organisationId,
      organisationName: organisationName,
      createdBy: createdBy ?? this.createdBy,
      assignedTo: clearAssignedTo ? null : (assignedTo ?? this.assignedTo),
      status: status ?? this.status,
      priority: priority,
      dueDate: dueDate,
      completedAt: completedAt ?? this.completedAt,
      tags: tags,
      isArchived: isArchived,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: readEntityId(json),
      title: safeString(json['title'], 'Untitled Task'),
      description: safeNullableString(json['description']),
      project: ProjectSummaryModel.fromDynamic(json['project']),
      organisationId: readRefId(json['organisationId']) ?? '',
      organisationName: safeNullableString(json['organisationName']),
      createdBy: UserSummaryModel.fromDynamic(json['createdBy']),
      assignedTo: json['assignedTo'] == null
          ? null
          : UserSummaryModel.fromDynamic(json['assignedTo']),
      status: json['status'] == null
          ? TaskStatus.todo
          : TaskStatus.fromJsonValue(json['status']),
      priority: json['priority'] == null
          ? TaskPriority.medium
          : TaskPriority.fromJsonValue(json['priority']),
      dueDate: safeNullableDateTime(json['dueDate']),
      completedAt: safeNullableDateTime(json['completedAt']),
      tags: safeStringList(json['tags']),
      isArchived: safeBool(json['isArchived'], false),
      createdAt: safeDateTime(json['createdAt']),
      updatedAt: safeDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => _$TaskModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        project,
        organisationId,
        organisationName,
        createdBy,
        assignedTo,
        status,
        priority,
        dueDate,
        completedAt,
        tags,
        isArchived,
        createdAt,
        updatedAt,
      ];
}

@JsonSerializable()
@TaskPriorityConverter()
@TaskStatusConverter()
class TaskCreateRequest {
  const TaskCreateRequest({
    required this.title,
    required this.description,
    required this.projectId,
    this.assignedTo,
    this.priority = TaskPriority.medium,
    this.status = TaskStatus.todo,
    this.dueDate,
    this.tags = const [],
  });

  final String title;
  final String description;
  @JsonKey(name: 'project')
  final String projectId;
  final String? assignedTo;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime? dueDate;
  final List<String> tags;

  factory TaskCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$TaskCreateRequestFromJson(json);

  Map<String, dynamic> toJson() => _$TaskCreateRequestToJson(this);
}

@JsonSerializable()
@TaskPriorityConverter()
@TaskStatusConverter()
class TaskUpdateRequest {
  const TaskUpdateRequest({
    this.title,
    this.description,
    this.projectId,
    this.assignedTo,
    this.priority,
    this.status,
    this.dueDate,
    this.tags,
    this.isArchived,
  });

  final String? title;
  final String? description;
  @JsonKey(name: 'project')
  final String? projectId;
  final String? assignedTo;
  final TaskPriority? priority;
  final TaskStatus? status;
  final DateTime? dueDate;
  final List<String>? tags;
  final bool? isArchived;

  factory TaskUpdateRequest.fromJson(Map<String, dynamic> json) =>
      _$TaskUpdateRequestFromJson(json);

  Map<String, dynamic> toJson() => _$TaskUpdateRequestToJson(this);
}

@JsonSerializable()
@TaskStatusConverter()
class UpdateTaskStatusRequest {
  const UpdateTaskStatusRequest({required this.status});

  final TaskStatus status;

  factory UpdateTaskStatusRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateTaskStatusRequestFromJson(json);

  Map<String, dynamic> toJson() => _$UpdateTaskStatusRequestToJson(this);
}

@JsonSerializable(includeIfNull: true)
class AssignTaskRequest {
  const AssignTaskRequest({this.assignedTo});

  final String? assignedTo;

  factory AssignTaskRequest.fromJson(Map<String, dynamic> json) =>
      _$AssignTaskRequestFromJson(json);

  Map<String, dynamic> toJson() => _$AssignTaskRequestToJson(this);
}
