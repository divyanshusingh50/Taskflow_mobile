// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'project_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$ProjectMemberModelToJson(ProjectMemberModel instance) =>
    <String, dynamic>{
      'stringify': instance.stringify,
      'hashCode': instance.hashCode,
      'user': instance.user,
      'role': const ProjectMemberRoleConverter().toJson(instance.role),
      'joinedAt': instance.joinedAt?.toIso8601String(),
      'props': instance.props,
    };

Map<String, dynamic> _$ProjectModelToJson(ProjectModel instance) =>
    <String, dynamic>{
      'stringify': instance.stringify,
      'hashCode': instance.hashCode,
      '_id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'organisationId': instance.organisationId,
      'organisationName': instance.organisationName,
      'owner': instance.owner,
      'members': instance.members,
      'color': instance.color,
      'status': const ProjectStatusConverter().toJson(instance.status),
      'taskCount': instance.taskCount,
      'completedTaskCount': instance.completedTaskCount,
      'progress': instance.progress,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
      'computedProgress': instance.computedProgress,
      'props': instance.props,
    };

Map<String, dynamic> _$ProjectSummaryModelToJson(
  ProjectSummaryModel instance,
) => <String, dynamic>{
  'stringify': instance.stringify,
  'hashCode': instance.hashCode,
  '_id': instance.id,
  'name': instance.name,
  'color': instance.color,
  'status': const ProjectStatusConverter().toJson(instance.status),
  'props': instance.props,
};

ProjectCreateRequest _$ProjectCreateRequestFromJson(
  Map<String, dynamic> json,
) => ProjectCreateRequest(
  name: json['name'] as String,
  description: json['description'] as String,
  owner: json['owner'] as String?,
  members: (json['members'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  color: json['color'] as String?,
  status: const ProjectStatusConverter().fromJson(json['status']),
);

Map<String, dynamic> _$ProjectCreateRequestToJson(
  ProjectCreateRequest instance,
) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'owner': instance.owner,
  'members': instance.members,
  'color': instance.color,
  'status': _$JsonConverterToJson<dynamic, ProjectStatus>(
    instance.status,
    const ProjectStatusConverter().toJson,
  ),
};

Json? _$JsonConverterToJson<Json, Value>(
  Value? value,
  Json? Function(Value value) toJson,
) => value == null ? null : toJson(value);

ProjectUpdateRequest _$ProjectUpdateRequestFromJson(
  Map<String, dynamic> json,
) => ProjectUpdateRequest(
  name: json['name'] as String?,
  description: json['description'] as String?,
  owner: json['owner'] as String?,
  members: (json['members'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  color: json['color'] as String?,
  status: const ProjectStatusConverter().fromJson(json['status']),
);

Map<String, dynamic> _$ProjectUpdateRequestToJson(
  ProjectUpdateRequest instance,
) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'owner': instance.owner,
  'members': instance.members,
  'color': instance.color,
  'status': _$JsonConverterToJson<dynamic, ProjectStatus>(
    instance.status,
    const ProjectStatusConverter().toJson,
  ),
};

AddProjectMemberRequest _$AddProjectMemberRequestFromJson(
  Map<String, dynamic> json,
) => AddProjectMemberRequest(userId: json['userId'] as String);

Map<String, dynamic> _$AddProjectMemberRequestToJson(
  AddProjectMemberRequest instance,
) => <String, dynamic>{'userId': instance.userId};
