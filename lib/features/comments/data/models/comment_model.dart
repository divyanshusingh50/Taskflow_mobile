import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

part 'comment_model.g.dart';

@JsonSerializable()
class CommentModel extends Equatable {
  const CommentModel({
    required this.id,
    required this.taskId,
    required this.user,
    required this.message,
    this.isEdited = false,
    required this.createdAt,
    required this.updatedAt,
  });

  @JsonKey(name: '_id')
  final String id;
  @JsonKey(name: 'task', readValue: readObjectId)
  final String taskId;
  final UserSummaryModel user;
  final String message;
  final bool isEdited;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory CommentModel.fromJson(Map<String, dynamic> json) =>
      _$CommentModelFromJson(json);

  Map<String, dynamic> toJson() => _$CommentModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        taskId,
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
