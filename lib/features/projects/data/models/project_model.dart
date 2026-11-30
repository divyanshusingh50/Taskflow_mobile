import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

part 'project_model.g.dart';

@JsonSerializable()
@ProjectMemberRoleConverter()
class ProjectMemberModel extends Equatable {
  const ProjectMemberModel({
    required this.user,
    required this.role,
    required this.joinedAt,
  });

  final UserSummaryModel user;
  final ProjectMemberRole role;
  final DateTime joinedAt;

  factory ProjectMemberModel.fromJson(Map<String, dynamic> json) =>
      _$ProjectMemberModelFromJson(json);

  Map<String, dynamic> toJson() => _$ProjectMemberModelToJson(this);

  @override
  List<Object?> get props => [user, role, joinedAt];
}

@JsonSerializable()
@ProjectStatusConverter()
@ProjectMemberRoleConverter()
class ProjectModel extends Equatable {
  const ProjectModel({
    required this.id,
    required this.name,
    this.description,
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

  ProjectSummaryModel toSummary() => ProjectSummaryModel(
        id: id,
        name: name,
        color: color,
        status: status,
      );

  factory ProjectModel.fromJson(Map<String, dynamic> json) =>
      _$ProjectModelFromJson(json);

  Map<String, dynamic> toJson() => _$ProjectModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        name,
        description,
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

@JsonSerializable()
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

  factory ProjectSummaryModel.fromJson(Map<String, dynamic> json) =>
      _$ProjectSummaryModelFromJson(json);

  Map<String, dynamic> toJson() => _$ProjectSummaryModelToJson(this);

  @override
  List<Object?> get props => [id, name, color, status];
}

@JsonSerializable()
class ProjectCreateRequest {
  const ProjectCreateRequest({
    required this.name,
    this.description,
    this.color,
  });

  final String name;
  final String? description;
  final String? color;

  factory ProjectCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$ProjectCreateRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ProjectCreateRequestToJson(this);
}

@JsonSerializable()
class ProjectUpdateRequest {
  const ProjectUpdateRequest({
    required this.name,
    this.description,
    this.color,
  });

  final String name;
  final String? description;
  final String? color;

  factory ProjectUpdateRequest.fromJson(Map<String, dynamic> json) =>
      _$ProjectUpdateRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ProjectUpdateRequestToJson(this);
}

@JsonSerializable()
@ProjectMemberRoleConverter()
class AddProjectMemberRequest {
  const AddProjectMemberRequest({
    required this.userId,
    required this.role,
  });

  final String userId;
  final ProjectMemberRole role;

  factory AddProjectMemberRequest.fromJson(Map<String, dynamic> json) =>
      _$AddProjectMemberRequestFromJson(json);

  Map<String, dynamic> toJson() => _$AddProjectMemberRequestToJson(this);
}
