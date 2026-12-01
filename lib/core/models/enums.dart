import 'package:json_annotation/json_annotation.dart';

enum WorkType {
  itSoftware,
  itServices,
  consulting,
  marketing,
  finance,
  healthcare,
  education,
  manufacturing,
  construction,
  retail,
  other,
  unknown;

  String get apiValue {
    switch (this) {
      case WorkType.itSoftware:
        return 'IT_SOFTWARE';
      case WorkType.itServices:
        return 'IT_SERVICES';
      case WorkType.consulting:
        return 'CONSULTING';
      case WorkType.marketing:
        return 'MARKETING';
      case WorkType.finance:
        return 'FINANCE';
      case WorkType.healthcare:
        return 'HEALTHCARE';
      case WorkType.education:
        return 'EDUCATION';
      case WorkType.manufacturing:
        return 'MANUFACTURING';
      case WorkType.construction:
        return 'CONSTRUCTION';
      case WorkType.retail:
        return 'RETAIL';
      case WorkType.other:
        return 'OTHER';
      case WorkType.unknown:
        return 'OTHER';
    }
  }

  String get label {
    switch (this) {
      case WorkType.itSoftware:
        return 'IT Software';
      case WorkType.itServices:
        return 'IT Services';
      case WorkType.consulting:
        return 'Consulting';
      case WorkType.marketing:
        return 'Marketing';
      case WorkType.finance:
        return 'Finance';
      case WorkType.healthcare:
        return 'Healthcare';
      case WorkType.education:
        return 'Education';
      case WorkType.manufacturing:
        return 'Manufacturing';
      case WorkType.construction:
        return 'Construction';
      case WorkType.retail:
        return 'Retail';
      case WorkType.other:
        return 'Other';
      case WorkType.unknown:
        return 'Other';
    }
  }

  static List<WorkType> get selectableValues => const [
        WorkType.itSoftware,
        WorkType.itServices,
        WorkType.consulting,
        WorkType.marketing,
        WorkType.finance,
        WorkType.healthcare,
        WorkType.education,
        WorkType.manufacturing,
        WorkType.construction,
        WorkType.retail,
        WorkType.other,
      ];

  static WorkType fromJsonValue(dynamic value) {
    switch (value?.toString().trim().toUpperCase()) {
      case 'IT_SOFTWARE':
        return WorkType.itSoftware;
      case 'IT_SERVICES':
        return WorkType.itServices;
      case 'CONSULTING':
        return WorkType.consulting;
      case 'MARKETING':
        return WorkType.marketing;
      case 'FINANCE':
        return WorkType.finance;
      case 'HEALTHCARE':
        return WorkType.healthcare;
      case 'EDUCATION':
        return WorkType.education;
      case 'MANUFACTURING':
        return WorkType.manufacturing;
      case 'CONSTRUCTION':
        return WorkType.construction;
      case 'RETAIL':
        return WorkType.retail;
      case 'OTHER':
        return WorkType.other;
      default:
        return WorkType.unknown;
    }
  }
}

class WorkTypeConverter implements JsonConverter<WorkType, dynamic> {
  const WorkTypeConverter();

  @override
  WorkType fromJson(dynamic json) => WorkType.fromJsonValue(json);

  @override
  String toJson(WorkType object) => object.apiValue;
}

enum UserRole {
  user,
  orgAdmin,
  admin,
  superAdmin,
  unknown;

  bool get isAdmin =>
      this == UserRole.orgAdmin ||
      this == UserRole.admin ||
      this == UserRole.superAdmin;

  String get apiValue {
    switch (this) {
      case UserRole.user:
        return 'user';
      case UserRole.orgAdmin:
        return 'org_admin';
      case UserRole.admin:
        return 'admin';
      case UserRole.superAdmin:
        return 'super_admin';
      case UserRole.unknown:
        return 'unknown';
    }
  }

  String get label {
    switch (this) {
      case UserRole.user:
        return 'User';
      case UserRole.orgAdmin:
        return 'Org Admin';
      case UserRole.admin:
        return 'Admin';
      case UserRole.superAdmin:
        return 'Super Admin';
      case UserRole.unknown:
        return 'User';
    }
  }

  static UserRole fromJsonValue(dynamic value) {
    switch (value?.toString().trim()) {
      case 'user':
        return UserRole.user;
      case 'org_admin':
        return UserRole.orgAdmin;
      case 'admin':
        return UserRole.admin;
      case 'super_admin':
        return UserRole.superAdmin;
      default:
        return UserRole.unknown;
    }
  }
}

class UserRoleConverter implements JsonConverter<UserRole, dynamic> {
  const UserRoleConverter();

  @override
  UserRole fromJson(dynamic json) => UserRole.fromJsonValue(json);

  @override
  String toJson(UserRole object) => object.apiValue;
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
        return 'Member';
    }
  }

  static ProjectMemberRole fromJsonValue(dynamic value) {
    switch (value?.toString().trim()) {
      case 'admin':
        return ProjectMemberRole.admin;
      case 'member':
        return ProjectMemberRole.member;
      default:
        return ProjectMemberRole.unknown;
    }
  }
}

class ProjectMemberRoleConverter
    implements JsonConverter<ProjectMemberRole, dynamic> {
  const ProjectMemberRoleConverter();

  @override
  ProjectMemberRole fromJson(dynamic json) =>
      ProjectMemberRole.fromJsonValue(json);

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

  static ProjectStatus fromJsonValue(dynamic value) {
    switch (value?.toString().trim()) {
      case 'active':
        return ProjectStatus.active;
      case 'archived':
        return ProjectStatus.archived;
      default:
        return ProjectStatus.unknown;
    }
  }
}

class ProjectStatusConverter implements JsonConverter<ProjectStatus, dynamic> {
  const ProjectStatusConverter();

  @override
  ProjectStatus fromJson(dynamic json) => ProjectStatus.fromJsonValue(json);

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
        return 'Completed';
      case TaskStatus.unknown:
        return 'unknown';
    }
  }

  static TaskStatus fromJsonValue(dynamic value) {
    switch (value?.toString().trim()) {
      case 'todo':
        return TaskStatus.todo;
      case 'inProgress':
        return TaskStatus.inProgress;
      case 'Completed':
      case 'completed':
        return TaskStatus.completed;
      default:
        return TaskStatus.unknown;
    }
  }
}

class TaskStatusConverter implements JsonConverter<TaskStatus, dynamic> {
  const TaskStatusConverter();

  @override
  TaskStatus fromJson(dynamic json) => TaskStatus.fromJsonValue(json);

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

  static TaskPriority fromJsonValue(dynamic value) {
    switch (value?.toString().trim()) {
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
}

class TaskPriorityConverter implements JsonConverter<TaskPriority, dynamic> {
  const TaskPriorityConverter();

  @override
  TaskPriority fromJson(dynamic json) => TaskPriority.fromJsonValue(json);

  @override
  String toJson(TaskPriority object) => object.name;
}

enum NotificationType {
  taskAssigned,
  taskUpdated,
  taskCompleted,
  commentAdded,
  projectMemberAdded,
  projectMemberRemoved,
  unknown;

  String get label {
    switch (this) {
      case NotificationType.taskAssigned:
        return 'Task assigned';
      case NotificationType.taskUpdated:
        return 'Task updated';
      case NotificationType.taskCompleted:
        return 'Task completed';
      case NotificationType.commentAdded:
        return 'New comment';
      case NotificationType.projectMemberAdded:
        return 'Project invite';
      case NotificationType.projectMemberRemoved:
        return 'Removed from project';
      case NotificationType.unknown:
        return 'Notification';
    }
  }

  String get apiValue {
    switch (this) {
      case NotificationType.taskAssigned:
        return 'task_assigned';
      case NotificationType.taskUpdated:
        return 'task_updated';
      case NotificationType.taskCompleted:
        return 'task_completed';
      case NotificationType.commentAdded:
        return 'comment_added';
      case NotificationType.projectMemberAdded:
        return 'project_member_added';
      case NotificationType.projectMemberRemoved:
        return 'project_member_removed';
      case NotificationType.unknown:
        return 'unknown';
    }
  }

  static NotificationType fromJsonValue(dynamic value) {
    switch (value?.toString().trim()) {
      case 'task_assigned':
      case 'assigned':
        return NotificationType.taskAssigned;
      case 'task_updated':
      case 'updated':
        return NotificationType.taskUpdated;
      case 'task_completed':
      case 'completed':
        return NotificationType.taskCompleted;
      case 'comment_added':
      case 'comment':
        return NotificationType.commentAdded;
      case 'project_member_added':
      case 'projectInvite':
        return NotificationType.projectMemberAdded;
      case 'project_member_removed':
        return NotificationType.projectMemberRemoved;
      default:
        return NotificationType.unknown;
    }
  }
}

class NotificationTypeConverter
    implements JsonConverter<NotificationType, dynamic> {
  const NotificationTypeConverter();

  @override
  NotificationType fromJson(dynamic json) =>
      NotificationType.fromJsonValue(json);

  @override
  String toJson(NotificationType object) => object.apiValue;
}

enum ActivityAction {
  created,
  updated,
  deleted,
  completed,
  assigned,
  statusChanged,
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
      case ActivityAction.statusChanged:
        return 'Status changed';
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

  String get apiValue {
    switch (this) {
      case ActivityAction.created:
        return 'created';
      case ActivityAction.updated:
        return 'updated';
      case ActivityAction.deleted:
        return 'deleted';
      case ActivityAction.completed:
        return 'completed';
      case ActivityAction.assigned:
        return 'assigned';
      case ActivityAction.statusChanged:
        return 'status_changed';
      case ActivityAction.commented:
        return 'commented';
      case ActivityAction.memberAdded:
        return 'member_added';
      case ActivityAction.memberRemoved:
        return 'member_removed';
      case ActivityAction.unknown:
        return 'unknown';
    }
  }

  static ActivityAction fromJsonValue(dynamic value) {
    switch (value?.toString().trim()) {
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
      case 'status_changed':
        return ActivityAction.statusChanged;
      case 'commented':
        return ActivityAction.commented;
      case 'member_added':
      case 'memberAdded':
        return ActivityAction.memberAdded;
      case 'member_removed':
      case 'memberRemoved':
        return ActivityAction.memberRemoved;
      default:
        return ActivityAction.unknown;
    }
  }
}

class ActivityActionConverter
    implements JsonConverter<ActivityAction, dynamic> {
  const ActivityActionConverter();

  @override
  ActivityAction fromJson(dynamic json) => ActivityAction.fromJsonValue(json);

  @override
  String toJson(ActivityAction object) => object.apiValue;
}

enum ActivityEntityType {
  project,
  task,
  comment,
  member,
  unknown;

  static ActivityEntityType fromJsonValue(dynamic value) {
    switch (value?.toString().trim()) {
      case 'project':
        return ActivityEntityType.project;
      case 'task':
        return ActivityEntityType.task;
      case 'comment':
        return ActivityEntityType.comment;
      case 'member':
        return ActivityEntityType.member;
      default:
        return ActivityEntityType.unknown;
    }
  }
}

class ActivityEntityTypeConverter
    implements JsonConverter<ActivityEntityType, dynamic> {
  const ActivityEntityTypeConverter();

  @override
  ActivityEntityType fromJson(dynamic json) =>
      ActivityEntityType.fromJsonValue(json);

  @override
  String toJson(ActivityEntityType object) => object.name;
}
