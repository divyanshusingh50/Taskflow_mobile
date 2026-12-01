import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/health_status_model.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/comments/data/models/comment_model.dart';
import 'package:taskflow_mobile/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_mobile/features/notifications/data/models/notification_model.dart';
import 'package:taskflow_mobile/features/organisations/data/models/organisation_model.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';

void main() {
  group('Model JSON serialization (model_guide.md + null safety)', () {
    test('parses AuthResponseModel with accessToken or token and empty profileImage', () {
      final auth = AuthResponseModel.fromJson({
        'token': 'signup-jwt-123',
        'user': {
          '_id': '674b1a2c9f1b2c0012345678',
          'name': 'Aarav Sharma',
          'email': 'aarav@example.com',
          'profileImage': '',
          'role': 'user',
          'isActive': true,
          'createdAt': '2026-11-30T13:30:00.000Z',
          'updatedAt': '2026-11-30T13:30:00.000Z',
        },
      });

      expect(auth.accessToken, 'signup-jwt-123');
      expect(auth.user.id, '674b1a2c9f1b2c0012345678');
      expect(auth.user.profileImage, isNull);
      expect(auth.user.role, UserRole.user);
      expect(auth.user.toJson().containsKey('passwordHash'), isFalse);
    });

    test('parses TaskModel with Completed enum, string refs, and null fields', () {
      final task = TaskModel.fromJson({
        '_id': '674b1c059f1b2c0012345690',
        'title': 'Build task status badge',
        'description': null,
        'project': '674b1b109f1b2c0012345680',
        'createdBy': '674b1a2c9f1b2c0012345678',
        'assignedTo': null,
        'status': 'Completed',
        'priority': null,
        'dueDate': null,
        'completedAt': null,
        'tags': null,
        'isArchived': null,
        'createdAt': null,
        'updatedAt': null,
      });

      expect(task.id, '674b1c059f1b2c0012345690');
      expect(task.project.id, '674b1b109f1b2c0012345680');
      expect(task.createdBy.id, '674b1a2c9f1b2c0012345678');
      expect(task.assignedTo, isNull);
      expect(task.status, TaskStatus.completed);
      expect(task.status.apiValue, 'Completed');
      expect(task.priority, TaskPriority.medium);
      expect(task.tags, isEmpty);
      expect(task.isArchived, isFalse);

      final unknownStatusTask = TaskModel.fromJson({
        '_id': 't2',
        'status': 'unexpected_status',
      });
      expect(unknownStatusTask.status, TaskStatus.unknown);
    });

    test('AssignTaskRequest explicitly serializes null assignedTo', () {
      const req = AssignTaskRequest(assignedTo: null);
      final map = req.toJson();
      expect(map.containsKey('assignedTo'), isTrue);
      expect(map['assignedTo'], isNull);
    });

    test('parses ProjectModel with UserSummary[] or string[] members', () {
      final populated = ProjectModel.fromJson({
        '_id': '674b1b109f1b2c0012345680',
        'name': 'TaskFlow Web App',
        'description': 'Frontend and API integration',
        'owner': {
          '_id': 'u1',
          'name': 'Aarav Sharma',
          'email': 'aarav@example.com',
          'profileImage': '',
        },
        'members': [
          {
            '_id': 'u2',
            'name': 'Priya Verma',
            'email': 'priya@example.com',
            'profileImage': '',
          },
        ],
        'color': null,
        'status': 'active',
      });

      expect(populated.owner.id, 'u1');
      expect(populated.members.length, 1);
      expect(populated.members.first.user.name, 'Priya Verma');
      expect(populated.members.first.joinedAt, isNull);
      expect(populated.color, '#3B82F6');

      final unpopulated = ProjectModel.fromJson({
        '_id': 'p2',
        'name': 'Unpopulated',
        'owner': 'u1',
        'members': ['u1', 'u2'],
      });
      expect(unpopulated.owner.id, 'u1');
      expect(unpopulated.members.map((m) => m.user.id).toList(), ['u1', 'u2']);
    });

    test('parses CommentModel, NotificationModel, and ActivityLogModel per model_guide.md', () {
      final comment = CommentModel.fromJson({
        '_id': 'c1',
        'task': {'_id': 't1', 'title': 'Task', 'status': 'todo'},
        'user': {
          '_id': 'u1',
          'name': 'Priya Verma',
          'email': 'priya@example.com',
        },
        'message': 'Ready for review',
      });
      expect(comment.taskId, 't1');
      expect(comment.taskRef?.title, 'Task');

      final notification = NotificationModel.fromJson({
        '_id': 'n1',
        'recipient': 'u2',
        'sender': {
          '_id': 'u1',
          'name': 'Aarav',
          'email': 'aarav@example.com',
        },
        'task': {'_id': 't1', 'title': 'Build badge', 'status': 'inProgress'},
        'project': {'_id': 'p1', 'name': 'Web App', 'color': '#3B82F6', 'status': 'active'},
        'type': 'task_assigned',
        'message': 'Aarav assigned you',
        'isRead': false,
        'readAt': null,
      });
      expect(notification.recipient?.id, 'u2');
      expect(notification.taskId, 't1');
      expect(notification.taskRef?.status, TaskStatus.inProgress);
      expect(notification.projectId, 'p1');
      expect(notification.type, NotificationType.taskAssigned);

      final activity = ActivityLogModel.fromJson({
        '_id': 'a1',
        'user': 'u2',
        'project': 'p1',
        'task': 't1',
        'action': 'status_changed',
        'entityType': 'task',
        'description': 'Changed task status',
        'metadata': {'previousStatus': 'todo', 'newStatus': 'inProgress'},
      });
      expect(activity.action, ActivityAction.statusChanged);
      expect(activity.entityType, ActivityEntityType.task);
      expect(activity.metadata['newStatus'], 'inProgress');
    });

    test('handles completely empty/null maps without throwing TypeError', () {
      expect(() => UserModel.fromJson(const {}), returnsNormally);
      expect(() => ProjectModel.fromJson(const {}), returnsNormally);
      expect(() => TaskModel.fromJson(const {}), returnsNormally);
      expect(() => CommentModel.fromJson(const {}), returnsNormally);
      expect(() => NotificationModel.fromJson(const {}), returnsNormally);
      expect(() => ActivityLogModel.fromJson(const {}), returnsNormally);
      expect(() => DashboardSummaryModel.fromJson(const {}), returnsNormally);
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
        ],
      });
      expect(summary.hasChartData, isTrue);
      expect(summary.statusDistribution.length, 1);
    });

    test('parses API_GUIDE pagination envelope, HealthStatusModel, and request DTOs', () {
      final paginated = ApiResponseParser.extractPaginated(
        {
          'message': 'Activity history fetched',
          'data': [
            {
              '_id': 'a1',
              'user': 'u1',
              'action': 'created',
              'entityType': 'project',
              'description': 'Created project',
            },
          ],
          'pagination': {'total': 30, 'page': 1, 'limit': 20, 'totalPages': 2},
        },
        ActivityLogModel.fromJson,
      );
      expect(paginated.items.length, 1);
      expect(paginated.meta.total, 30);
      expect(paginated.meta.hasNextPage, isTrue);

      final health = HealthStatusModel.fromJson({
        'message': 'Taskflow server is running',
        'status': true,
      });
      expect(health.status, isTrue);
      expect(health.message, 'Taskflow server is running');

      const projectReq = ProjectCreateRequest(
        name: 'App',
        description: 'Mobile app',
        owner: 'u1',
      );
      expect(projectReq.toJson()['owner'], 'u1');

      const taskReq = TaskCreateRequest(
        title: 'Build UI',
        description: 'Screens',
        projectId: 'p1',
      );
      expect(taskReq.toJson()['project'], 'p1');
      expect(taskReq.toJson().containsKey('createdBy'), isFalse);

      const commentReq = CreateCommentRequest(
        message: 'Looks good',
      );
      expect(commentReq.toJson(), {'message': 'Looks good'});
    });

    test('parses OrganisationModel, WorkType, and UserModel multi-tenant org fields',
        () {
      final org = OrganisationModel.fromJson({
        '_id': 'org123',
        'name': 'Acme Corp',
        'description': 'Cloud engineering',
        'workType': 'IT_SOFTWARE',
        'industry': 'Enterprise SaaS',
        'location': {
          'city': 'Bengaluru',
          'state': 'Karnataka',
          'country': 'India',
        },
        'isActive': true,
      });
      expect(org.id, 'org123');
      expect(org.workType, WorkType.itSoftware);
      expect(org.location.formatted, 'Bengaluru, Karnataka, India');

      final orgUser = UserModel.fromJson({
        '_id': 'u-org-admin',
        'name': 'Maya Rao',
        'email': 'maya@acme.com',
        'role': 'org_admin',
        'organisationId': {
          '_id': 'org123',
          'name': 'Acme Corp',
          'workType': 'IT_SOFTWARE',
        },
      });
      expect(orgUser.role, UserRole.orgAdmin);
      expect(orgUser.isAdmin, isTrue);
      expect(orgUser.organisationId, 'org123');
      expect(orgUser.displayOrganisationName, 'Acme Corp');

      final regularUser = UserModel.fromJson({
        '_id': 'u-user',
        'name': 'Sam Lee',
        'email': 'sam@acme.com',
        'role': 'user',
        'organisationId': 'org123',
      });
      expect(regularUser.isAdmin, isFalse);
      expect(regularUser.organisationId, 'org123');

      final regReq = const OrganisationRegisterRequest(
        name: 'Acme Corp',
        description: 'Cloud engineering',
        location: LocationModel(
          city: 'Bengaluru',
          state: 'Karnataka',
          country: 'India',
        ),
        workType: WorkType.itSoftware,
        industry: 'Enterprise SaaS',
        admin: OrganisationAdminPayload(
          name: 'Maya Rao',
          email: 'maya@acme.com',
          password: 'Password123',
        ),
      ).toJson();
      expect(regReq['workType'], 'IT_SOFTWARE');
      expect((regReq['admin'] as Map)['email'], 'maya@acme.com');
    });
  });
}
