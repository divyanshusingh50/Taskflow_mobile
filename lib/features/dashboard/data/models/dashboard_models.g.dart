// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$DashboardSummaryModelToJson(
  DashboardSummaryModel instance,
) => <String, dynamic>{
  'stringify': instance.stringify,
  'hashCode': instance.hashCode,
  'totalTasks': instance.totalTasks,
  'todoTasks': instance.todoTasks,
  'inProgressTasks': instance.inProgressTasks,
  'completedTasks': instance.completedTasks,
  'overdueTasks': instance.overdueTasks,
  'completionRate': instance.completionRate,
  'statusDistribution': instance.statusDistribution,
  'priorityDistribution': instance.priorityDistribution,
  'recentProjects': instance.recentProjects,
  'upcomingTasks': instance.upcomingTasks,
  'recentActivities': instance.recentActivities,
  'hasChartData': instance.hasChartData,
  'props': instance.props,
};

Map<String, dynamic> _$TaskDistributionModelToJson(
  TaskDistributionModel instance,
) => <String, dynamic>{
  'stringify': instance.stringify,
  'hashCode': instance.hashCode,
  'label': instance.label,
  'count': instance.count,
  'props': instance.props,
};

Map<String, dynamic> _$TaskTrendPointModelToJson(
  TaskTrendPointModel instance,
) => <String, dynamic>{
  'stringify': instance.stringify,
  'hashCode': instance.hashCode,
  'date': instance.date.toIso8601String(),
  'createdCount': instance.createdCount,
  'completedCount': instance.completedCount,
  'props': instance.props,
};
