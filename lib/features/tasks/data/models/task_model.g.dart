// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TaskModel _$TaskModelFromJson(Map<String, dynamic> json) => TaskModel(
  id: json['_id'] as String,
  title: json['title'] as String,
  description: json['description'] as String?,
  project: ProjectSummaryModel.fromJson(
    json['project'] as Map<String, dynamic>,
  ),
  createdBy: UserSummaryModel.fromJson(
    json['createdBy'] as Map<String, dynamic>,
  ),
  assignedTo: json['assignedTo'] == null
      ? null
      : UserSummaryModel.fromJson(json['assignedTo'] as Map<String, dynamic>),
  status: json['status'] == null
      ? TaskStatus.todo
      : const TaskStatusConverter().fromJson(json['status'] as String?),
  priority: json['priority'] == null
      ? TaskPriority.medium
      : const TaskPriorityConverter().fromJson(json['priority'] as String?),
  dueDate: json['dueDate'] == null
      ? null
      : DateTime.parse(json['dueDate'] as String),
  completedAt: json['completedAt'] == null
      ? null
      : DateTime.parse(json['completedAt'] as String),
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  isArchived: json['isArchived'] as bool? ?? false,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$TaskModelToJson(TaskModel instance) => <String, dynamic>{
  '_id': instance.id,
  'title': instance.title,
  'description': instance.description,
  'project': instance.project,
  'createdBy': instance.createdBy,
  'assignedTo': instance.assignedTo,
  'status': const TaskStatusConverter().toJson(instance.status),
  'priority': const TaskPriorityConverter().toJson(instance.priority),
  'dueDate': instance.dueDate?.toIso8601String(),
  'completedAt': instance.completedAt?.toIso8601String(),
  'tags': instance.tags,
  'isArchived': instance.isArchived,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
};

TaskCreateRequest _$TaskCreateRequestFromJson(Map<String, dynamic> json) =>
    TaskCreateRequest(
      title: json['title'] as String,
      description: json['description'] as String?,
      projectId: json['project'] as String,
      assignedTo: json['assignedTo'] as String?,
      priority: json['priority'] == null
          ? TaskPriority.medium
          : const TaskPriorityConverter().fromJson(json['priority'] as String?),
      status: json['status'] == null
          ? TaskStatus.todo
          : const TaskStatusConverter().fromJson(json['status'] as String?),
      dueDate: json['dueDate'] == null
          ? null
          : DateTime.parse(json['dueDate'] as String),
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          const [],
    );

Map<String, dynamic> _$TaskCreateRequestToJson(TaskCreateRequest instance) =>
    <String, dynamic>{
      'title': instance.title,
      'description': instance.description,
      'project': instance.projectId,
      'assignedTo': instance.assignedTo,
      'priority': const TaskPriorityConverter().toJson(instance.priority),
      'status': const TaskStatusConverter().toJson(instance.status),
      'dueDate': instance.dueDate?.toIso8601String(),
      'tags': instance.tags,
    };

TaskUpdateRequest _$TaskUpdateRequestFromJson(Map<String, dynamic> json) =>
    TaskUpdateRequest(
      title: json['title'] as String,
      description: json['description'] as String?,
      assignedTo: json['assignedTo'] as String?,
      priority: json['priority'] == null
          ? TaskPriority.medium
          : const TaskPriorityConverter().fromJson(json['priority'] as String?),
      status: json['status'] == null
          ? TaskStatus.todo
          : const TaskStatusConverter().fromJson(json['status'] as String?),
      dueDate: json['dueDate'] == null
          ? null
          : DateTime.parse(json['dueDate'] as String),
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          const [],
    );

Map<String, dynamic> _$TaskUpdateRequestToJson(TaskUpdateRequest instance) =>
    <String, dynamic>{
      'title': instance.title,
      'description': instance.description,
      'assignedTo': instance.assignedTo,
      'priority': const TaskPriorityConverter().toJson(instance.priority),
      'status': const TaskStatusConverter().toJson(instance.status),
      'dueDate': instance.dueDate?.toIso8601String(),
      'tags': instance.tags,
    };

UpdateTaskStatusRequest _$UpdateTaskStatusRequestFromJson(
  Map<String, dynamic> json,
) => UpdateTaskStatusRequest(
  status: const TaskStatusConverter().fromJson(json['status'] as String?),
);

Map<String, dynamic> _$UpdateTaskStatusRequestToJson(
  UpdateTaskStatusRequest instance,
) => <String, dynamic>{
  'status': const TaskStatusConverter().toJson(instance.status),
};

AssignTaskRequest _$AssignTaskRequestFromJson(Map<String, dynamic> json) =>
    AssignTaskRequest(assignedTo: json['assignedTo'] as String?);

Map<String, dynamic> _$AssignTaskRequestToJson(AssignTaskRequest instance) =>
    <String, dynamic>{'assignedTo': instance.assignedTo};
