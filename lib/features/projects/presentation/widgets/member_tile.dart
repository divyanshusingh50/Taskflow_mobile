import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';

class MemberTile extends StatelessWidget {
  const MemberTile({
    super.key,
    required this.member,
    required this.isOwner,
    this.canManage = false,
    this.onRoleChanged,
    this.onRemove,
  });

  final ProjectMemberModel member;
  final bool isOwner;
  final bool canManage;
  final ValueChanged<ProjectMemberRole>? onRoleChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: UserAvatar(
        name: member.user.name,
        imageUrl: member.user.profileImage,
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              member.user.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isOwner) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Text(
                'Owner',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        member.joinedAt != null
            ? '${member.user.email} • Joined ${DateFormatter.formatDate(member.joinedAt)}'
            : member.user.email,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: canManage && !isOwner
          ? PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'admin') {
                  onRoleChanged?.call(ProjectMemberRole.admin);
                } else if (value == 'member') {
                  onRoleChanged?.call(ProjectMemberRole.member);
                } else if (value == 'remove') {
                  onRemove?.call();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: member.role == ProjectMemberRole.admin
                      ? 'member'
                      : 'admin',
                  child: Text(
                    member.role == ProjectMemberRole.admin
                        ? 'Make Member'
                        : 'Make Admin',
                  ),
                ),
                const PopupMenuItem(
                  value: 'remove',
                  child: Text(
                    'Remove from project',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
              child: Chip(
                label: Text(member.role.label),
                avatar: const Icon(Icons.arrow_drop_down, size: 18),
              ),
            )
          : Chip(label: Text(member.role.label)),
    );
  }
}
