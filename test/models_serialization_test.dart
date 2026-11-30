import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/comments/data/models/comment_model.dart';
import 'package:taskflow_mobile/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_mobile/features/notifications/data/models/notification_model.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';

void main() {
  group('Model JSON serialization', () {
    test('parses AuthResponseModel and UserModel without password fields', () {
      final json = {
        'accessToken': 'jwt-token-123',
        'user': {
          '_id': 'u1',
          'name': 'Alex Morgan',
          'email': 'alex@example.com',
          'profileImage': null,
          'role': 'user',
          'isActive': true,
          'createdAt': '2026-11-30T09:00:00.000Z',
          'updatedAt': '2026-11-30T09:00:00.000Z',
        },
      };

      final auth = AuthResponseModel.fromJson(json);
      expect(auth.accessToken, 'jwt-token-123');
      expect(auth.user.id, 'u1');
      expect(auth.user.role, UserRole.user);
      expect(auth.user.toJson().containsKey('passwordHash'), isFalse);
    });

    test('parses TaskModel with safe enum fallback for unknown values', () {
      final json = {
        '_id': 't1',
        'title': 'Build login',
        'description': 'Form and validation',
        'project': {
          '_id': 'p1',
          'name': 'Mobile Revamp',
          'color': '#4F7DF3',
          'status': 'active',
        },
        'createdBy': {
          '_id': 'u1',
          'name': 'Alex Morgan',
          'email': 'alex@example.com',
        },
        'assignedTo': null,
        'status': 'unexpected_status',
        'priority': 'high',
        'tags': ['flutter', 'auth'],
        'isArchived': false,
        'createdAt': '2026-11-30T09:00:00.000Z',
        'updatedAt': '2026-11-30T09:00:00.000Z',
      };

      final task = TaskModel.fromJson(json);
      expect(task.id, 't1');
      expect(task.status, TaskStatus.unknown);
      expect(task.priority, TaskPriority.high);
      expect(task.tags, ['flutter', 'auth']);
    });

    test('AssignTaskRequest explicitly serializes null assignedTo', () {
      const req = AssignTaskRequest(assignedTo: null);
      final map = req.toJson();
      expect(map.containsKey('assignedTo'), isTrue);
      expect(map['assignedTo'], isNull);
    });

    test('parses CommentModel and NotificationModel with populated or string refs', () {
      final comment = CommentModel.fromJson({
        '_id': 'c1',
        'task': {'_id': 't1', 'title': 'Task'},
        'user': {
          '_id': 'u1',
          'name': 'Alex',
          'email': 'alex@example.com',
        },
        'message': 'Ready for review',
        'isEdited': false,
        'createdAt': '2026-11-30T09:00:00.000Z',
        'updatedAt': '2026-11-30T09:00:00.000Z',
      });
      expect(comment.taskId, 't1');

      final notification = NotificationModel.fromJson({
        '_id': 'n1',
        'task': 't1',
        'project': 'p1',
        'type': 'projectInvite',
        'message': 'You were added to Mobile Revamp',
        'isRead': false,
        'createdAt': '2026-11-30T09:00:00.000Z',
      });
      expect(notification.taskId, 't1');
      expect(notification.projectId, 'p1');
      expect(notification.type, NotificationType.projectInvite);
    });

    test('parses paginated ProjectModel list and DashboardSummaryModel', () {
      final paginated = ApiResponseParser.extractPaginated(
        {
          'success': true,
          'data': [
            {
              '_id': 'p1',
              'name': 'Mobile App',
              'owner': {
                '_id': 'u1',
                'name': 'Alex',
                'email': 'alex@example.com',
              },
              'members': [],
              'status': 'active',
              'taskCount': 10,
              'completedTaskCount': 5,
              'createdAt': '2026-11-30T09:00:00.000Z',
              'updatedAt': '2026-11-30T09:00:00.000Z',
            },
          ],
          'meta': {'page': 1, 'limit': 20, 'total': 1, 'totalPages': 1},
        },
        ProjectModel.fromJson,
      );
      expect(paginated.items.length, 1);
      expect(paginated.items.first.computedProgress, 0.5);
      expect(paginated.meta.hasNextPage, isFalse);

      final summary = DashboardSummaryModel.fromJson({
        'totalTasks': 42,
        'todoTasks': 12,
        'inProgressTasks': 10,
        'completedTasks': 20,
        'overdueTasks': 3,
        'completionRate': 47.6,
        'statusDistribution': [
          {'label': 'To do', 'count': 12},
          {'label': 'In progress', 'count': 10},
          {'label': 'Completed', 'count': 20},
        ],
        'priorityDistribution': [],
        'recentProjects': [],
        'upcomingTasks': [],
        'recentActivities': [],
      });
      expect(summary.hasChartData, isTrue);
      expect(summary.statusDistribution.length, 3);
    });
  });
}
