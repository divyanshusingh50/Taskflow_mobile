import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

part 'activity_log_model.g.dart';

@JsonSerializable()
@ActivityActionConverter()
class ActivityLogModel extends Equatable {
  const ActivityLogModel({
    required this.id,
    required this.user,
    this.projectId,
    this.taskId,
    this.action = ActivityAction.unknown,
    required this.description,
    this.metadata,
    required this.createdAt,
  });

  @JsonKey(name: '_id')
  final String id;
  final UserSummaryModel user;
  @JsonKey(name: 'project', readValue: readObjectId)
  final String? projectId;
  @JsonKey(name: 'task', readValue: readObjectId)
  final String? taskId;
  final ActivityAction action;
  final String description;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;

  factory ActivityLogModel.fromJson(Map<String, dynamic> json) =>
      _$ActivityLogModelFromJson(json);

  Map<String, dynamic> toJson() => _$ActivityLogModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        user,
        projectId,
        taskId,
        action,
        description,
        metadata,
        createdAt,
      ];
}
