// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'comment_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$CommentModelToJson(CommentModel instance) =>
    <String, dynamic>{
      'stringify': instance.stringify,
      'hashCode': instance.hashCode,
      '_id': instance.id,
      'task': instance.taskId,
      'user': instance.user,
      'message': instance.message,
      'isEdited': instance.isEdited,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
      'props': instance.props,
    };

CreateCommentRequest _$CreateCommentRequestFromJson(
  Map<String, dynamic> json,
) => CreateCommentRequest(
  task: json['task'] as String,
  user: json['user'] as String,
  message: json['message'] as String,
  isEdited: json['isEdited'] as bool? ?? false,
);

Map<String, dynamic> _$CreateCommentRequestToJson(
  CreateCommentRequest instance,
) => <String, dynamic>{
  'task': instance.task,
  'user': instance.user,
  'message': instance.message,
  'isEdited': instance.isEdited,
};
