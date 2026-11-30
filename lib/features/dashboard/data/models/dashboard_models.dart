import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';

part 'dashboard_models.g.dart';

@JsonSerializable()
class DashboardSummaryModel extends Equatable {
  const DashboardSummaryModel({
    this.totalTasks = 0,
    this.todoTasks = 0,
    this.inProgressTasks = 0,
    this.completedTasks = 0,
    this.overdueTasks = 0,
    this.completionRate = 0.0,
    this.statusDistribution = const [],
    this.priorityDistribution = const [],
    this.recentProjects = const [],
    this.upcomingTasks = const [],
    this.recentActivities = const [],
  });

  final int totalTasks;
  final int todoTasks;
  final int inProgressTasks;
  final int completedTasks;
  final int overdueTasks;
  final double completionRate;
  final List<TaskDistributionModel> statusDistribution;
  final List<TaskDistributionModel> priorityDistribution;
  final List<ProjectModel> recentProjects;
  final List<TaskModel> upcomingTasks;
  final List<ActivityLogModel> recentActivities;

  bool get hasChartData =>
      totalTasks > 0 ||
      statusDistribution.any((item) => item.count > 0);

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) =>
      _$DashboardSummaryModelFromJson(json);

  Map<String, dynamic> toJson() => _$DashboardSummaryModelToJson(this);

  @override
  List<Object?> get props => [
        totalTasks,
        todoTasks,
        inProgressTasks,
        completedTasks,
        overdueTasks,
        completionRate,
        statusDistribution,
        priorityDistribution,
        recentProjects,
        upcomingTasks,
        recentActivities,
      ];
}

@JsonSerializable()
class TaskDistributionModel extends Equatable {
  const TaskDistributionModel({
    required this.label,
    required this.count,
  });

  final String label;
  final int count;

  factory TaskDistributionModel.fromJson(Map<String, dynamic> json) =>
      _$TaskDistributionModelFromJson(json);

  Map<String, dynamic> toJson() => _$TaskDistributionModelToJson(this);

  @override
  List<Object?> get props => [label, count];
}

@JsonSerializable()
class TaskTrendPointModel extends Equatable {
  const TaskTrendPointModel({
    required this.date,
    required this.createdCount,
    required this.completedCount,
  });

  final DateTime date;
  final int createdCount;
  final int completedCount;

  factory TaskTrendPointModel.fromJson(Map<String, dynamic> json) =>
      _$TaskTrendPointModelFromJson(json);

  Map<String, dynamic> toJson() => _$TaskTrendPointModelToJson(this);

  @override
  List<Object?> get props => [date, createdCount, completedCount];
}
