// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'project_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ProjectMemberModel _$ProjectMemberModelFromJson(Map<String, dynamic> json) =>
    ProjectMemberModel(
      user: UserSummaryModel.fromJson(json['user'] as Map<String, dynamic>),
      role: const ProjectMemberRoleConverter().fromJson(
        json['role'] as String?,
      ),
      joinedAt: DateTime.parse(json['joinedAt'] as String),
    );

Map<String, dynamic> _$ProjectMemberModelToJson(ProjectMemberModel instance) =>
    <String, dynamic>{
      'user': instance.user,
      'role': const ProjectMemberRoleConverter().toJson(instance.role),
      'joinedAt': instance.joinedAt.toIso8601String(),
    };

ProjectModel _$ProjectModelFromJson(Map<String, dynamic> json) => ProjectModel(
  id: json['_id'] as String,
  name: json['name'] as String,
  description: json['description'] as String?,
  owner: UserSummaryModel.fromJson(json['owner'] as Map<String, dynamic>),
  members:
      (json['members'] as List<dynamic>?)
          ?.map((e) => ProjectMemberModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  color: json['color'] as String?,
  status: json['status'] == null
      ? ProjectStatus.active
      : const ProjectStatusConverter().fromJson(json['status'] as String?),
  taskCount: (json['taskCount'] as num?)?.toInt(),
  completedTaskCount: (json['completedTaskCount'] as num?)?.toInt(),
  progress: (json['progress'] as num?)?.toDouble(),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$ProjectModelToJson(ProjectModel instance) =>
    <String, dynamic>{
      '_id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'owner': instance.owner,
      'members': instance.members,
      'color': instance.color,
      'status': const ProjectStatusConverter().toJson(instance.status),
      'taskCount': instance.taskCount,
      'completedTaskCount': instance.completedTaskCount,
      'progress': instance.progress,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

ProjectSummaryModel _$ProjectSummaryModelFromJson(Map<String, dynamic> json) =>
    ProjectSummaryModel(
      id: json['_id'] as String,
      name: json['name'] as String,
      color: json['color'] as String?,
      status: json['status'] == null
          ? ProjectStatus.active
          : const ProjectStatusConverter().fromJson(json['status'] as String?),
    );

Map<String, dynamic> _$ProjectSummaryModelToJson(
  ProjectSummaryModel instance,
) => <String, dynamic>{
  '_id': instance.id,
  'name': instance.name,
  'color': instance.color,
  'status': const ProjectStatusConverter().toJson(instance.status),
};

ProjectCreateRequest _$ProjectCreateRequestFromJson(
  Map<String, dynamic> json,
) => ProjectCreateRequest(
  name: json['name'] as String,
  description: json['description'] as String?,
  color: json['color'] as String?,
);

Map<String, dynamic> _$ProjectCreateRequestToJson(
  ProjectCreateRequest instance,
) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'color': instance.color,
};

ProjectUpdateRequest _$ProjectUpdateRequestFromJson(
  Map<String, dynamic> json,
) => ProjectUpdateRequest(
  name: json['name'] as String,
  description: json['description'] as String?,
  color: json['color'] as String?,
);

Map<String, dynamic> _$ProjectUpdateRequestToJson(
  ProjectUpdateRequest instance,
) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'color': instance.color,
};

AddProjectMemberRequest _$AddProjectMemberRequestFromJson(
  Map<String, dynamic> json,
) => AddProjectMemberRequest(
  userId: json['userId'] as String,
  role: const ProjectMemberRoleConverter().fromJson(json['role'] as String?),
);

Map<String, dynamic> _$AddProjectMemberRequestToJson(
  AddProjectMemberRequest instance,
) => <String, dynamic>{
  'userId': instance.userId,
  'role': const ProjectMemberRoleConverter().toJson(instance.role),
};
