// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$NotificationModelToJson(NotificationModel instance) =>
    <String, dynamic>{
      'stringify': instance.stringify,
      'hashCode': instance.hashCode,
      '_id': instance.id,
      'recipient': instance.recipient,
      'userId': instance.userId,
      'organisationId': instance.organisationId,
      'sender': instance.sender,
      'task': instance.taskId,
      'project': instance.projectId,
      'type': const NotificationTypeConverter().toJson(instance.type),
      'message': instance.message,
      'isRead': instance.isRead,
      'readAt': instance.readAt?.toIso8601String(),
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
      'props': instance.props,
    };
