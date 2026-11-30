import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/features/dashboard/data/models/dashboard_models.dart';

class StatusDonutChart extends StatelessWidget {
  const StatusDonutChart({
    super.key,
    required this.distribution,
  });

  final List<TaskDistributionModel> distribution;

  Color _colorForLabel(String label) {
    final normalized = label.toLowerCase();
    if (normalized.contains('progress')) return AppColors.inProgress;
    if (normalized.contains('complete') || normalized.contains('done')) {
      return AppColors.completed;
    }
    return AppColors.todo;
  }

  @override
  Widget build(BuildContext context) {
    final total = distribution.fold<int>(0, (sum, item) => sum + item.count);
    if (distribution.isEmpty || total == 0) {
      return const _ChartEmptyState(message: 'No task status data yet.');
    }

    return Column(
      children: [
        SizedBox(
          height: 190,
          child: PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: 48,
              sections: distribution
                  .where((e) => e.count > 0)
                  .map(
                    (item) => PieChartSectionData(
                      value: item.count.toDouble(),
                      color: _colorForLabel(item.label),
                      title: '${item.count}',
                      radius: 36,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: distribution
              .map(
                (item) => _LegendDot(
                  color: _colorForLabel(item.label),
                  label: '${item.label} (${item.count})',
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class PriorityBarChart extends StatelessWidget {
  const PriorityBarChart({
    super.key,
    required this.distribution,
  });

  final List<TaskDistributionModel> distribution;

  Color _colorForPriority(String label) {
    final normalized = label.toLowerCase();
    if (normalized.contains('high')) return AppColors.priorityHigh;
    if (normalized.contains('medium')) return AppColors.priorityMedium;
    return AppColors.priorityLow;
  }

  @override
  Widget build(BuildContext context) {
    final total = distribution.fold<int>(0, (sum, item) => sum + item.count);
    if (distribution.isEmpty || total == 0) {
      return const _ChartEmptyState(message: 'No priority data yet.');
    }

    final maxY = distribution
        .map((e) => e.count)
        .reduce((a, b) => a > b ? a : b)
        .toDouble();

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY + 2,
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(drawVerticalLine: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 28),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= distribution.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      distribution[idx].label,
                      style: const TextStyle(fontSize: 12),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(distribution.length, (idx) {
            final item = distribution[idx];
            return BarChartGroupData(
              x: idx,
              barRods: [
                BarChartRodData(
                  toY: item.count.toDouble(),
                  color: _colorForPriority(item.label),
                  width: 24,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class TrendsLineChart extends StatelessWidget {
  const TrendsLineChart({
    super.key,
    required this.points,
  });

  final List<TaskTrendPointModel> points;

  @override
  Widget build(BuildContext context) {
    final hasAny = points.any(
      (p) => p.createdCount > 0 || p.completedCount > 0,
    );
    if (points.isEmpty || !hasAny) {
      return const _ChartEmptyState(message: 'No trend data for this period.');
    }

    final createdSpots = <FlSpot>[];
    final completedSpots = <FlSpot>[];
    for (var i = 0; i < points.length; i++) {
      createdSpots.add(FlSpot(i.toDouble(), points[i].createdCount.toDouble()));
      completedSpots
          .add(FlSpot(i.toDouble(), points[i].completedCount.toDouble()));
    }

    return Column(
      children: [
        SizedBox(
          height: 210,
          child: LineChart(
            LineChartData(
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(drawVerticalLine: false),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: (points.length / 4).ceilToDouble().clamp(1, 10),
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= points.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          DateFormatter.formatMonthDay(points[idx].date),
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: createdSpots,
                  isCurved: true,
                  color: AppColors.primary,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                ),
                LineChartBarData(
                  spots: completedSpots,
                  isCurved: true,
                  color: AppColors.completed,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Wrap(
          spacing: 16,
          children: [
            _LegendDot(color: AppColors.primary, label: 'Created'),
            _LegendDot(color: AppColors.completed, label: 'Completed'),
          ],
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _ChartEmptyState extends StatelessWidget {
  const _ChartEmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: Center(
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ),
    );
  }
}
