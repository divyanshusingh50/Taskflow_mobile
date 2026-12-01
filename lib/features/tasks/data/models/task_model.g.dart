// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$TaskRefModelToJson(TaskRefModel instance) =>
    <String, dynamic>{
      'stringify': instance.stringify,
      'hashCode': instance.hashCode,
      '_id': instance.id,
      'title': instance.title,
      'status': const TaskStatusConverter().toJson(instance.status),
      'props': instance.props,
    };

Map<String, dynamic> _$TaskModelToJson(TaskModel instance) => <String, dynamic>{
  'stringify': instance.stringify,
  'hashCode': instance.hashCode,
  '_id': instance.id,
  'title': instance.title,
  'description': instance.description,
  'project': instance.project,
  'organisationId': instance.organisationId,
  'organisationName': instance.organisationName,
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
  'isOverdue': instance.isOverdue,
  'props': instance.props,
};

TaskCreateRequest _$TaskCreateRequestFromJson(Map<String, dynamic> json) =>
    TaskCreateRequest(
      title: json['title'] as String,
      description: json['description'] as String,
      projectId: json['project'] as String,
      assignedTo: json['assignedTo'] as String?,
      priority: json['priority'] == null
          ? TaskPriority.medium
          : const TaskPriorityConverter().fromJson(json['priority']),
      status: json['status'] == null
          ? TaskStatus.todo
          : const TaskStatusConverter().fromJson(json['status']),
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
      title: json['title'] as String?,
      description: json['description'] as String?,
      projectId: json['project'] as String?,
      assignedTo: json['assignedTo'] as String?,
      priority: const TaskPriorityConverter().fromJson(json['priority']),
      status: const TaskStatusConverter().fromJson(json['status']),
      dueDate: json['dueDate'] == null
          ? null
          : DateTime.parse(json['dueDate'] as String),
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList(),
      isArchived: json['isArchived'] as bool?,
    );

Map<String, dynamic> _$TaskUpdateRequestToJson(TaskUpdateRequest instance) =>
    <String, dynamic>{
      'title': instance.title,
      'description': instance.description,
      'project': instance.projectId,
      'assignedTo': instance.assignedTo,
      'priority': _$JsonConverterToJson<dynamic, TaskPriority>(
        instance.priority,
        const TaskPriorityConverter().toJson,
      ),
      'status': _$JsonConverterToJson<dynamic, TaskStatus>(
        instance.status,
        const TaskStatusConverter().toJson,
      ),
      'dueDate': instance.dueDate?.toIso8601String(),
      'tags': instance.tags,
      'isArchived': instance.isArchived,
    };

Json? _$JsonConverterToJson<Json, Value>(
  Value? value,
  Json? Function(Value value) toJson,
) => value == null ? null : toJson(value);

UpdateTaskStatusRequest _$UpdateTaskStatusRequestFromJson(
  Map<String, dynamic> json,
) => UpdateTaskStatusRequest(
  status: const TaskStatusConverter().fromJson(json['status']),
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
