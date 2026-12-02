import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/color_utils.dart';
import 'package:taskflow_mobile/core/widgets/member_avatar_row.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';

class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.project,
    required this.onTap,
  });

  final ProjectModel project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final swatch = ColorUtils.fromHex(project.color);
    final progress = project.computedProgress;
    final theme = Theme.of(context);
    final letter =
        project.name.trim().isNotEmpty ? project.name.trim()[0].toUpperCase() : 'P';
    final isArchived = project.status == ProjectStatus.archived;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: swatch,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      letter,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          project.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${project.members.length} ${project.members.length == 1 ? 'member' : 'members'}',
                              style: theme.textTheme.bodySmall,
                            ),
                            if (project.members.isNotEmpty)
                              MemberAvatarRow(
                                members: project.members
                                    .map((m) => m.user)
                                    .toList(growable: false),
                                colorSeed: project.id.hashCode,
                              ),
                            if (project.taskCount != null)
                              Text(
                                '• ${project.taskCount} tasks',
                                style: theme.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isArchived
                          ? AppColors.primaryLight
                          : AppColors.successLight,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isArchived
                            ? AppColors.border
                            : AppColors.completed.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      project.status.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            isArchived ? AppColors.primary : AppColors.completed,
                      ),
                    ),
                  ),
                ],
              ),
              if (project.description != null &&
                  project.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  project.description!,
                  style: theme.textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (project.taskCount != null || project.progress != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          color: swatch,
                          backgroundColor: AppColors.borderLight,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${(progress * 100).round()}%',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
