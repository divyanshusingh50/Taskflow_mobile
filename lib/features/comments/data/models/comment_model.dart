import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';

part 'comment_model.g.dart';

@JsonSerializable(createFactory: false)
class CommentModel extends Equatable {
  const CommentModel({
    required this.id,
    required this.taskId,
    this.taskRef,
    this.organisationId = '',
    required this.user,
    required this.message,
    this.isEdited = false,
    required this.createdAt,
    required this.updatedAt,
  });

  @JsonKey(name: '_id')
  final String id;
  @JsonKey(name: 'task')
  final String taskId;
  @JsonKey(includeToJson: false)
  final TaskRefModel? taskRef;
  final String organisationId;
  final UserSummaryModel user;
  final String message;
  final bool isEdited;
  final DateTime createdAt;
  final DateTime updatedAt;

  CommentModel copyWith({UserSummaryModel? user}) {
    return CommentModel(
      id: id,
      taskId: taskId,
      taskRef: taskRef,
      organisationId: organisationId,
      user: user ?? this.user,
      message: message,
      isEdited: isEdited,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final rawTask = json['task'];
    return CommentModel(
      id: readEntityId(json),
      taskId: readRefId(rawTask) ?? '',
      taskRef: rawTask is Map ? TaskRefModel.fromDynamic(rawTask) : null,
      organisationId: readRefId(json['organisationId']) ?? '',
      user: UserSummaryModel.fromDynamic(json['user']),
      message: safeString(json['message']),
      isEdited: safeBool(json['isEdited'], false),
      createdAt: safeDateTime(json['createdAt']),
      updatedAt: safeDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => _$CommentModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        taskId,
        taskRef,
        organisationId,
        user,
        message,
        isEdited,
        createdAt,
        updatedAt,
      ];
}

@JsonSerializable()
class CreateCommentRequest {
  const CreateCommentRequest({required this.message});

  final String message;

  factory CreateCommentRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateCommentRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CreateCommentRequestToJson(this);
}
