// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_log_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$ActivityLogModelToJson(ActivityLogModel instance) =>
    <String, dynamic>{
      'stringify': instance.stringify,
      'hashCode': instance.hashCode,
      '_id': instance.id,
      'user': instance.user,
      'userId': instance.userId,
      'organisationId': instance.organisationId,
      'project': instance.projectId,
      'task': instance.taskId,
      'action': const ActivityActionConverter().toJson(instance.action),
      'entityType': _$JsonConverterToJson<dynamic, ActivityEntityType>(
        instance.entityType,
        const ActivityEntityTypeConverter().toJson,
      ),
      'description': instance.description,
      'metadata': instance.metadata,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
      'props': instance.props,
    };

Json? _$JsonConverterToJson<Json, Value>(
  Value? value,
  Json? Function(Value value) toJson,
) => value == null ? null : toJson(value);

CreateActivityRequest _$CreateActivityRequestFromJson(
  Map<String, dynamic> json,
) => CreateActivityRequest(
  action: const ActivityActionConverter().fromJson(json['action']),
  description: json['description'] as String,
  project: json['project'] as String?,
  task: json['task'] as String?,
  entityType: const ActivityEntityTypeConverter().fromJson(json['entityType']),
  metadata: json['metadata'] as Map<String, dynamic>?,
);

Map<String, dynamic> _$CreateActivityRequestToJson(
  CreateActivityRequest instance,
) => <String, dynamic>{
  'action': const ActivityActionConverter().toJson(instance.action),
  'description': instance.description,
  'project': instance.project,
  'task': instance.task,
  'entityType': _$JsonConverterToJson<dynamic, ActivityEntityType>(
    instance.entityType,
    const ActivityEntityTypeConverter().toJson,
  ),
  'metadata': instance.metadata,
};
