import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/widgets/dashboard_charts.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/projects_bloc.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  String _period = 'week';
  String? _projectId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    context.read<DashboardBloc>().add(
          AnalyticsRequested(period: _period, projectId: _projectId),
        );
  }

  @override
  Widget build(BuildContext context) {
    final projects = context.watch<ProjectsBloc>().state.items;

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics & Trends')),
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          final summary = state.summary;
          if (state.isTrendsLoading && summary == null) {
            return const AppLoader(message: 'Loading analytics...');
          }
          if (state.errorMessage != null && summary == null) {
            return ErrorStateView(
              message: state.errorMessage!,
              onRetry: _load,
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _load(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'week', label: Text('Week')),
                          ButtonSegment(value: 'month', label: Text('Month')),
                        ],
                        selected: {_period},
                        onSelectionChanged: (selected) {
                          setState(() => _period = selected.first);
                          _load();
                        },
                      ),
                    ),
                  ],
                ),
                if (projects.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: _projectId,
                    decoration: const InputDecoration(
                      labelText: 'Filter by project',
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('All projects'),
                      ),
                      ...projects.map(
                        (p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(p.name, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _projectId = value);
                      _load();
                    },
                  ),
                ],
                if (state.isTrendsLoading) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
                const SizedBox(height: 16),
                if (summary != null) ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.overdue,
                      ),
                      title: const Text('Overdue Tasks'),
                      trailing: Text(
                        '${summary.overdueTasks}',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.overdue,
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Status Distribution',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          StatusDonutChart(
                            distribution: summary.statusDistribution,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Priority Breakdown',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 16),
                          PriorityBarChart(
                            distribution: summary.priorityDistribution,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Created vs Completed Trend',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 16),
                        TrendsLineChart(points: state.trends),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
