import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

part 'project_model.g.dart';

@JsonSerializable(createFactory: false)
@ProjectMemberRoleConverter()
class ProjectMemberModel extends Equatable {
  const ProjectMemberModel({
    required this.user,
    this.role = ProjectMemberRole.member,
    this.joinedAt,
  });

  final UserSummaryModel user;
  final ProjectMemberRole role;
  final DateTime? joinedAt;

  factory ProjectMemberModel.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('user')) {
      return ProjectMemberModel(
        user: UserSummaryModel.fromDynamic(json['user']),
        role: json['role'] == null
            ? ProjectMemberRole.member
            : ProjectMemberRole.fromJsonValue(json['role']),
        joinedAt: safeNullableDateTime(json['joinedAt']),
      );
    }
    return ProjectMemberModel(
      user: UserSummaryModel.fromJson(json),
      role: ProjectMemberRole.member,
      joinedAt: safeNullableDateTime(json['joinedAt']),
    );
  }

  static ProjectMemberModel? fromDynamic(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      if (value.isEmpty) return null;
      return ProjectMemberModel(
        user: UserSummaryModel(id: value, name: 'Member', email: ''),
        role: ProjectMemberRole.member,
      );
    }
    if (value is Map) {
      return ProjectMemberModel.fromJson(safeMap(value));
    }
    return null;
  }

  static List<ProjectMemberModel> fromDynamicList(dynamic value) {
    if (value is! List) return const [];
    return value
        .map(fromDynamic)
        .whereType<ProjectMemberModel>()
        .toList();
  }

  Map<String, dynamic> toJson() => _$ProjectMemberModelToJson(this);

  @override
  List<Object?> get props => [user, role, joinedAt];
}

@JsonSerializable(createFactory: false)
@ProjectStatusConverter()
@ProjectMemberRoleConverter()
class ProjectModel extends Equatable {
  const ProjectModel({
    required this.id,
    required this.name,
    this.description,
    this.organisationId = '',
    this.organisationName,
    required this.owner,
    this.members = const [],
    this.color,
    this.status = ProjectStatus.active,
    this.taskCount,
    this.completedTaskCount,
    this.progress,
    required this.createdAt,
    required this.updatedAt,
  });

  @JsonKey(name: '_id')
  final String id;
  final String name;
  final String? description;
  final String organisationId;
  final String? organisationName;
  final UserSummaryModel owner;
  final List<ProjectMemberModel> members;
  final String? color;
  final ProjectStatus status;
  final int? taskCount;
  final int? completedTaskCount;
  final double? progress;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool isOwner(String userId) => owner.id == userId;

  bool canManage(String userId) {
    if (isOwner(userId)) return true;
    return members.any(
      (m) => m.user.id == userId && m.role == ProjectMemberRole.admin,
    );
  }

  double get computedProgress {
    if (progress != null) return progress!.clamp(0.0, 1.0);
    if (taskCount != null && taskCount! > 0 && completedTaskCount != null) {
      return (completedTaskCount! / taskCount!).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  ProjectModel copyWith({
    UserSummaryModel? owner,
    List<ProjectMemberModel>? members,
    int? taskCount,
    int? completedTaskCount,
    double? progress,
  }) {
    return ProjectModel(
      id: id,
      name: name,
      description: description,
      organisationId: organisationId,
      organisationName: organisationName,
      owner: owner ?? this.owner,
      members: members ?? this.members,
      color: color,
      status: status,
      taskCount: taskCount ?? this.taskCount,
      completedTaskCount: completedTaskCount ?? this.completedTaskCount,
      progress: progress ?? this.progress,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  ProjectSummaryModel toSummary() => ProjectSummaryModel(
        id: id,
        name: name,
        color: color,
        status: status,
      );

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      id: readEntityId(json),
      name: safeString(json['name'], 'Untitled Project'),
      description: safeNullableString(json['description']),
      organisationId: readRefId(json['organisationId']) ?? '',
      organisationName: safeNullableString(json['organisationName']),
      owner: UserSummaryModel.fromDynamic(json['owner']),
      members: ProjectMemberModel.fromDynamicList(json['members']),
      color: safeNullableString(json['color']) ?? '#3B82F6',
      status: json['status'] == null
          ? ProjectStatus.active
          : ProjectStatus.fromJsonValue(json['status']),
      taskCount: safeNullableInt(json['taskCount']),
      completedTaskCount: safeNullableInt(json['completedTaskCount']),
      progress: safeNullableDouble(json['progress']),
      createdAt: safeDateTime(json['createdAt']),
      updatedAt: safeDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => _$ProjectModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        organisationId,
        organisationName,
        owner,
        members,
        color,
        status,
        taskCount,
        completedTaskCount,
        progress,
        createdAt,
        updatedAt,
      ];
}

@JsonSerializable(createFactory: false)
@ProjectStatusConverter()
class ProjectSummaryModel extends Equatable {
  const ProjectSummaryModel({
    required this.id,
    required this.name,
    this.color,
    this.status = ProjectStatus.active,
  });

  @JsonKey(name: '_id')
  final String id;
  final String name;
  final String? color;
  final ProjectStatus status;

  factory ProjectSummaryModel.fromJson(Map<String, dynamic> json) {
    return ProjectSummaryModel(
      id: readEntityId(json),
      name: safeString(json['name'], 'Project'),
      color: safeNullableString(json['color']) ?? '#3B82F6',
      status: json['status'] == null
          ? ProjectStatus.active
          : ProjectStatus.fromJsonValue(json['status']),
    );
  }

  factory ProjectSummaryModel.fromDynamic(dynamic value) {
    if (value is String) {
      return ProjectSummaryModel(
        id: value,
        name: 'Project',
        color: '#3B82F6',
      );
    }
    if (value is Map) {
      return ProjectSummaryModel.fromJson(safeMap(value));
    }
    return const ProjectSummaryModel(
      id: '',
      name: 'Project',
      color: '#3B82F6',
    );
  }

  Map<String, dynamic> toJson() => _$ProjectSummaryModelToJson(this);

  @override
  List<Object?> get props => [id, name, color, status];
}

@JsonSerializable()
@ProjectStatusConverter()
class ProjectCreateRequest {
  const ProjectCreateRequest({
    required this.name,
    required this.description,
    this.owner,
    this.members,
    this.color,
    this.status,
  });

  final String name;
  final String description;
  final String? owner;
  final List<String>? members;
  final String? color;
  final ProjectStatus? status;

  factory ProjectCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$ProjectCreateRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ProjectCreateRequestToJson(this);
}

@JsonSerializable()
@ProjectStatusConverter()
class ProjectUpdateRequest {
  const ProjectUpdateRequest({
    this.name,
    this.description,
    this.owner,
    this.members,
    this.color,
    this.status,
  });

  final String? name;
  final String? description;
  final String? owner;
  final List<String>? members;
  final String? color;
  final ProjectStatus? status;

  factory ProjectUpdateRequest.fromJson(Map<String, dynamic> json) =>
      _$ProjectUpdateRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ProjectUpdateRequestToJson(this);
}

@JsonSerializable()
class AddProjectMemberRequest {
  const AddProjectMemberRequest({
    required this.userId,
  });

  final String userId;

  factory AddProjectMemberRequest.fromJson(Map<String, dynamic> json) =>
      _$AddProjectMemberRequestFromJson(json);

  Map<String, dynamic> toJson() => _$AddProjectMemberRequestToJson(this);
}
