import 'package:json_annotation/json_annotation.dart';

enum UserRole {
  user,
  admin,
  unknown,
}

class UserRoleConverter implements JsonConverter<UserRole, String?> {
  const UserRoleConverter();

  @override
  UserRole fromJson(String? json) {
    switch (json) {
      case 'user':
        return UserRole.user;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.unknown;
    }
  }

  @override
  String toJson(UserRole object) => object.name;
}

enum ProjectMemberRole {
  admin,
  member,
  unknown;

  String get label {
    switch (this) {
      case ProjectMemberRole.admin:
        return 'Admin';
      case ProjectMemberRole.member:
        return 'Member';
      case ProjectMemberRole.unknown:
        return 'Unknown';
    }
  }
}

class ProjectMemberRoleConverter
    implements JsonConverter<ProjectMemberRole, String?> {
  const ProjectMemberRoleConverter();

  @override
  ProjectMemberRole fromJson(String? json) {
    switch (json) {
      case 'admin':
        return ProjectMemberRole.admin;
      case 'member':
        return ProjectMemberRole.member;
      default:
        return ProjectMemberRole.unknown;
    }
  }

  @override
  String toJson(ProjectMemberRole object) => object.name;
}

enum ProjectStatus {
  active,
  archived,
  unknown;

  String get label {
    switch (this) {
      case ProjectStatus.active:
        return 'Active';
      case ProjectStatus.archived:
        return 'Archived';
      case ProjectStatus.unknown:
        return 'Unknown';
    }
  }
}

class ProjectStatusConverter implements JsonConverter<ProjectStatus, String?> {
  const ProjectStatusConverter();

  @override
  ProjectStatus fromJson(String? json) {
    switch (json) {
      case 'active':
        return ProjectStatus.active;
      case 'archived':
        return ProjectStatus.archived;
      default:
        return ProjectStatus.unknown;
    }
  }

  @override
  String toJson(ProjectStatus object) => object.name;
}

enum TaskStatus {
  todo,
  inProgress,
  completed,
  unknown;

  String get label {
    switch (this) {
      case TaskStatus.todo:
        return 'To do';
      case TaskStatus.inProgress:
        return 'In progress';
      case TaskStatus.completed:
        return 'Completed';
      case TaskStatus.unknown:
        return 'Unknown';
    }
  }

  String get apiValue {
    switch (this) {
      case TaskStatus.todo:
        return 'todo';
      case TaskStatus.inProgress:
        return 'inProgress';
      case TaskStatus.completed:
        return 'completed';
      case TaskStatus.unknown:
        return 'unknown';
    }
  }
}

class TaskStatusConverter implements JsonConverter<TaskStatus, String?> {
  const TaskStatusConverter();

  @override
  TaskStatus fromJson(String? json) {
    switch (json) {
      case 'todo':
        return TaskStatus.todo;
      case 'inProgress':
        return TaskStatus.inProgress;
      case 'completed':
        return TaskStatus.completed;
      default:
        return TaskStatus.unknown;
    }
  }

  @override
  String toJson(TaskStatus object) => object.apiValue;
}

enum TaskPriority {
  low,
  medium,
  high,
  unknown;

  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
      case TaskPriority.unknown:
        return 'Unknown';
    }
  }
}

class TaskPriorityConverter implements JsonConverter<TaskPriority, String?> {
  const TaskPriorityConverter();

  @override
  TaskPriority fromJson(String? json) {
    switch (json) {
      case 'low':
        return TaskPriority.low;
      case 'medium':
        return TaskPriority.medium;
      case 'high':
        return TaskPriority.high;
      default:
        return TaskPriority.unknown;
    }
  }

  @override
  String toJson(TaskPriority object) => object.name;
}

enum NotificationType {
  assigned,
  updated,
  completed,
  comment,
  projectInvite,
  unknown;

  String get label {
    switch (this) {
      case NotificationType.assigned:
        return 'Assigned';
      case NotificationType.updated:
        return 'Updated';
      case NotificationType.completed:
        return 'Completed';
      case NotificationType.comment:
        return 'Comment';
      case NotificationType.projectInvite:
        return 'Project Invite';
      case NotificationType.unknown:
        return 'Notification';
    }
  }
}

class NotificationTypeConverter
    implements JsonConverter<NotificationType, String?> {
  const NotificationTypeConverter();

  @override
  NotificationType fromJson(String? json) {
    switch (json) {
      case 'assigned':
        return NotificationType.assigned;
      case 'updated':
        return NotificationType.updated;
      case 'completed':
        return NotificationType.completed;
      case 'comment':
        return NotificationType.comment;
      case 'projectInvite':
        return NotificationType.projectInvite;
      default:
        return NotificationType.unknown;
    }
  }

  @override
  String toJson(NotificationType object) => object.name;
}

enum ActivityAction {
  created,
  updated,
  deleted,
  completed,
  assigned,
  commented,
  memberAdded,
  memberRemoved,
  unknown;

  String get label {
    switch (this) {
      case ActivityAction.created:
        return 'Created';
      case ActivityAction.updated:
        return 'Updated';
      case ActivityAction.deleted:
        return 'Deleted';
      case ActivityAction.completed:
        return 'Completed';
      case ActivityAction.assigned:
        return 'Assigned';
      case ActivityAction.commented:
        return 'Commented';
      case ActivityAction.memberAdded:
        return 'Member added';
      case ActivityAction.memberRemoved:
        return 'Member removed';
      case ActivityAction.unknown:
        return 'Activity';
    }
  }
}

class ActivityActionConverter
    implements JsonConverter<ActivityAction, String?> {
  const ActivityActionConverter();

  @override
  ActivityAction fromJson(String? json) {
    switch (json) {
      case 'created':
        return ActivityAction.created;
      case 'updated':
        return ActivityAction.updated;
      case 'deleted':
        return ActivityAction.deleted;
      case 'completed':
        return ActivityAction.completed;
      case 'assigned':
        return ActivityAction.assigned;
      case 'commented':
        return ActivityAction.commented;
      case 'memberAdded':
        return ActivityAction.memberAdded;
      case 'memberRemoved':
        return ActivityAction.memberRemoved;
      default:
        return ActivityAction.unknown;
    }
  }

  @override
  String toJson(ActivityAction object) => object.name;
}
