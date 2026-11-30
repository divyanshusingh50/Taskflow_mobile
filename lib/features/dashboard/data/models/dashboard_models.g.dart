// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DashboardSummaryModel _$DashboardSummaryModelFromJson(
  Map<String, dynamic> json,
) => DashboardSummaryModel(
  totalTasks: (json['totalTasks'] as num?)?.toInt() ?? 0,
  todoTasks: (json['todoTasks'] as num?)?.toInt() ?? 0,
  inProgressTasks: (json['inProgressTasks'] as num?)?.toInt() ?? 0,
  completedTasks: (json['completedTasks'] as num?)?.toInt() ?? 0,
  overdueTasks: (json['overdueTasks'] as num?)?.toInt() ?? 0,
  completionRate: (json['completionRate'] as num?)?.toDouble() ?? 0.0,
  statusDistribution:
      (json['statusDistribution'] as List<dynamic>?)
          ?.map(
            (e) => TaskDistributionModel.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const [],
  priorityDistribution:
      (json['priorityDistribution'] as List<dynamic>?)
          ?.map(
            (e) => TaskDistributionModel.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const [],
  recentProjects:
      (json['recentProjects'] as List<dynamic>?)
          ?.map((e) => ProjectModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  upcomingTasks:
      (json['upcomingTasks'] as List<dynamic>?)
          ?.map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  recentActivities:
      (json['recentActivities'] as List<dynamic>?)
          ?.map((e) => ActivityLogModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$DashboardSummaryModelToJson(
  DashboardSummaryModel instance,
) => <String, dynamic>{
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
};

TaskDistributionModel _$TaskDistributionModelFromJson(
  Map<String, dynamic> json,
) => TaskDistributionModel(
  label: json['label'] as String,
  count: (json['count'] as num).toInt(),
);

Map<String, dynamic> _$TaskDistributionModelToJson(
  TaskDistributionModel instance,
) => <String, dynamic>{'label': instance.label, 'count': instance.count};

TaskTrendPointModel _$TaskTrendPointModelFromJson(Map<String, dynamic> json) =>
    TaskTrendPointModel(
      date: DateTime.parse(json['date'] as String),
      createdCount: (json['createdCount'] as num).toInt(),
      completedCount: (json['completedCount'] as num).toInt(),
    );

Map<String, dynamic> _$TaskTrendPointModelToJson(
  TaskTrendPointModel instance,
) => <String, dynamic>{
  'date': instance.date.toIso8601String(),
  'createdCount': instance.createdCount,
  'completedCount': instance.completedCount,
};
