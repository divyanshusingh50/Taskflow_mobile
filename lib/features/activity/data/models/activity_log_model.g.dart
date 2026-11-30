// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_log_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ActivityLogModel _$ActivityLogModelFromJson(Map<String, dynamic> json) =>
    ActivityLogModel(
      id: json['_id'] as String,
      user: UserSummaryModel.fromJson(json['user'] as Map<String, dynamic>),
      projectId: readObjectId(json, 'project') as String?,
      taskId: readObjectId(json, 'task') as String?,
      action: json['action'] == null
          ? ActivityAction.unknown
          : const ActivityActionConverter().fromJson(json['action'] as String?),
      description: json['description'] as String,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$ActivityLogModelToJson(ActivityLogModel instance) =>
    <String, dynamic>{
      '_id': instance.id,
      'user': instance.user,
      'project': instance.projectId,
      'task': instance.taskId,
      'action': const ActivityActionConverter().toJson(instance.action),
      'description': instance.description,
      'metadata': instance.metadata,
      'createdAt': instance.createdAt.toIso8601String(),
    };
