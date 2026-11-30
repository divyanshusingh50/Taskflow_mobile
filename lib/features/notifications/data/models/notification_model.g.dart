// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationModel _$NotificationModelFromJson(Map<String, dynamic> json) =>
    NotificationModel(
      id: json['_id'] as String,
      sender: json['sender'] == null
          ? null
          : UserSummaryModel.fromJson(json['sender'] as Map<String, dynamic>),
      taskId: readObjectId(json, 'task') as String?,
      projectId: readObjectId(json, 'project') as String?,
      type: json['type'] == null
          ? NotificationType.unknown
          : const NotificationTypeConverter().fromJson(json['type'] as String?),
      message: json['message'] as String,
      isRead: json['isRead'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$NotificationModelToJson(NotificationModel instance) =>
    <String, dynamic>{
      '_id': instance.id,
      'sender': instance.sender,
      'task': instance.taskId,
      'project': instance.projectId,
      'type': const NotificationTypeConverter().toJson(instance.type),
      'message': instance.message,
      'isRead': instance.isRead,
      'createdAt': instance.createdAt.toIso8601String(),
    };
