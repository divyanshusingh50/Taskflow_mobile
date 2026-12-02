import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/notifications/data/models/notification_model.dart';
import 'package:taskflow_mobile/features/notifications/data/repositories/notifications_repository.dart';
import 'package:taskflow_mobile/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/project_details_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/data/repositories/tasks_repository.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/kanban_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/task_details_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/tasks_bloc.dart';

class MockProjectsRepository extends Mock implements ProjectsRepository {}

class MockTasksRepository extends Mock implements TasksRepository {}

class MockNotificationsRepository extends Mock
    implements NotificationsRepository {}

class MockActivityRepository extends Mock implements ActivityRepository {}

void main() {
  const userSummary = UserSummaryModel(
    id: 'u1',
    name: 'Alex Morgan',
    email: 'alex@example.com',
  );

  const projectSummary = ProjectSummaryModel(
    id: 'p1',
    name: 'Mobile Revamp',
    color: '#4F7DF3',
  );

  final project1 = ProjectModel(
    id: 'p1',
    name: 'Mobile Revamp',
    owner: userSummary,
    createdAt: DateTime.utc(2026, 11, 30),
    updatedAt: DateTime.utc(2026, 11, 30),
  );

  final project2 = ProjectModel(
    id: 'p2',
    name: 'Backend API',
    owner: userSummary,
    createdAt: DateTime.utc(2026, 11, 30),
    updatedAt: DateTime.utc(2026, 11, 30),
  );

  final task1 = TaskModel(
    id: 't1',
    title: 'Design auth flow',
    project: projectSummary,
    createdBy: userSummary,
    status: TaskStatus.todo,
    priority: TaskPriority.high,
    createdAt: DateTime.utc(2026, 11, 30),
    updatedAt: DateTime.utc(2026, 11, 30),
  );

  group('ProjectsBloc', () {
    late MockProjectsRepository projectsRepository;

    setUp(() {
      projectsRepository = MockProjectsRepository();
    });

    blocTest<ProjectsBloc, ProjectsState>(
      'loads page 1 and appends page 2 without discarding page 1',
      build: () {
        when(
          () => projectsRepository.getProjects(
            page: 1,
            limit: any(named: 'limit'),
            search: any(named: 'search'),
            status: any(named: 'status'),
          ),
        ).thenAnswer(
          (_) async => PaginatedResponse(
            items: [project1],
            meta: const PaginationMeta(
              page: 1,
              limit: 20,
              total: 2,
              totalPages: 2,
            ),
          ),
        );
        when(
          () => projectsRepository.getProjects(
            page: 2,
            limit: any(named: 'limit'),
            search: any(named: 'search'),
            status: any(named: 'status'),
          ),
        ).thenAnswer(
          (_) async => PaginatedResponse(
            items: [project2],
            meta: const PaginationMeta(
              page: 2,
              limit: 20,
              total: 2,
              totalPages: 2,
            ),
          ),
        );
        return ProjectsBloc(projectsRepository: projectsRepository);
      },
      act: (bloc) async {
        bloc.add(const ProjectsRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ProjectsNextPageRequested());
      },
      verify: (bloc) {
        expect(bloc.state.status, ProjectsLoadStatus.loaded);
        expect(bloc.state.items, [project1, project2]);
        expect(bloc.state.hasMore, isFalse);
      },
    );
  });

  group('TasksBloc & KanbanBloc', () {
    late MockTasksRepository tasksRepository;

    setUp(() {
      tasksRepository = MockTasksRepository();
    });

    blocTest<TasksBloc, TasksState>(
      'updates task status inline when TaskQuickStatusUpdated succeeds',
      build: () {
        when(
          () => tasksRepository.getTasks(
            page: any(named: 'page'),
            limit: any(named: 'limit'),
            projectId: any(named: 'projectId'),
            status: any(named: 'status'),
            priority: any(named: 'priority'),
            assignedTo: any(named: 'assignedTo'),
            dueAfter: any(named: 'dueAfter'),
            dueBefore: any(named: 'dueBefore'),
            search: any(named: 'search'),
            sort: any(named: 'sort'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer(
          (_) async => PaginatedResponse(
            items: [task1],
            meta: const PaginationMeta(
              page: 1,
              limit: 20,
              total: 1,
              totalPages: 1,
            ),
          ),
        );
        when(
          () => tasksRepository.updateTaskStatus('t1', TaskStatus.completed),
        ).thenAnswer((_) async => task1.copyWith(status: TaskStatus.completed));
        return TasksBloc(tasksRepository: tasksRepository);
      },
      act: (bloc) async {
        bloc.add(const TasksRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const TaskQuickStatusUpdated(
            taskId: 't1',
            status: TaskStatus.completed,
          ),
        );
      },
      verify: (bloc) {
        expect(bloc.state.items.first.status, TaskStatus.completed);
      },
    );

    blocTest<KanbanBloc, KanbanState>(
      'rolls back optimistic column move if API fails',
      build: () {
        when(
          () => tasksRepository.getTasks(
            projectId: any(named: 'projectId'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer(
          (_) async => PaginatedResponse(
            items: [task1],
            meta: const PaginationMeta(
              page: 1,
              limit: 100,
              total: 1,
              totalPages: 1,
            ),
          ),
        );
        when(
          () => tasksRepository.updateTaskStatus('t1', TaskStatus.inProgress),
        ).thenThrow(const ServerFailure('Unable to update status'));
        return KanbanBloc(tasksRepository: tasksRepository);
      },
      act: (bloc) async {
        bloc.add(const KanbanRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const KanbanTaskMoved(
            taskId: 't1',
            targetStatus: TaskStatus.inProgress,
          ),
        );
      },
      verify: (bloc) {
        expect(bloc.state.tasks.first.status, TaskStatus.todo);
        expect(bloc.state.errorMessage, 'Unable to update status');
      },
    );
  });

  group('NotificationsBloc', () {
    late MockNotificationsRepository notificationsRepository;

    setUp(() {
      notificationsRepository = MockNotificationsRepository();
    });

    blocTest<NotificationsBloc, NotificationsState>(
      'decrements unread count when marking a notification read',
      build: () {
        final unread = NotificationModel(
          id: 'n1',
          type: NotificationType.taskAssigned,
          message: 'Task assigned',
          isRead: false,
          createdAt: DateTime.utc(2026, 11, 30),
        );
        when(
          () => notificationsRepository.getNotifications(
            recipientId: 'u1',
            page: any(named: 'page'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer(
          (_) async => PaginatedResponse(
            items: [unread],
            meta: const PaginationMeta(
              page: 1,
              limit: 20,
              total: 1,
              totalPages: 1,
            ),
          ),
        );
        when(() => notificationsRepository.getUnreadCount(recipientId: 'u1'))
            .thenAnswer((_) async => 1);
        when(
          () => notificationsRepository.markAsRead(
            'n1',
            recipientId: any(named: 'recipientId'),
          ),
        ).thenAnswer((_) async => unread.copyWith(isRead: true));
        return NotificationsBloc(
          notificationsRepository: notificationsRepository,
        );
      },
      act: (bloc) async {
        bloc.add(const NotificationsRequested(recipientId: 'u1'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const NotificationMarkedRead(notificationId: 'n1', recipientId: 'u1'),
        );
      },
      verify: (bloc) {
        expect(bloc.state.unreadCount, 0);
        expect(bloc.state.items.first.isRead, isTrue);
      },
    );
  });

  group('ProjectDetailsBloc', () {
    late MockProjectsRepository projectsRepository;
    late MockTasksRepository tasksRepository;
    late MockActivityRepository activityRepository;

    setUp(() {
      projectsRepository = MockProjectsRepository();
      tasksRepository = MockTasksRepository();
      activityRepository = MockActivityRepository();
    });

    blocTest<ProjectDetailsBloc, ProjectDetailsState>(
      'marks isNotFound true when GET /projects/:id throws NotFoundFailure (404)',
      build: () {
        when(() => projectsRepository.getProjectById('p-restricted'))
            .thenThrow(const NotFoundFailure('Project not found'));
        when(
          () => tasksRepository.getTasks(
            projectId: 'p-restricted',
            limit: any(named: 'limit'),
          ),
        ).thenAnswer(
          (_) async => PaginatedResponse<TaskModel>(
            items: const [],
            meta: PaginationMeta.empty(),
          ),
        );
        when(
          () => activityRepository.getActivity(
            projectId: 'p-restricted',
            limit: any(named: 'limit'),
          ),
        ).thenAnswer(
          (_) async => PaginatedResponse<ActivityLogModel>(
            items: const [],
            meta: PaginationMeta.empty(),
          ),
        );
        return ProjectDetailsBloc(
          projectsRepository: projectsRepository,
          tasksRepository: tasksRepository,
          activityRepository: activityRepository,
        );
      },
      act: (bloc) =>
          bloc.add(const ProjectDetailsRequested('p-restricted')),
      verify: (bloc) {
        expect(bloc.state.status, ProjectDetailsStatus.failure);
        expect(bloc.state.isNotFound, isTrue);
        expect(bloc.state.project, isNull);
      },
    );
  });

  group('TaskDetailsBloc', () {
    late MockProjectsRepository projectsRepository;
    late MockTasksRepository tasksRepository;
    late MockActivityRepository activityRepository;

    setUp(() {
      projectsRepository = MockProjectsRepository();
      tasksRepository = MockTasksRepository();
      activityRepository = MockActivityRepository();
    });

    blocTest<TaskDetailsBloc, TaskDetailsState>(
      'marks isNotFound true when GET /tasks/:id throws NotFoundFailure (404)',
      build: () {
        when(() => tasksRepository.getTaskById('t-restricted'))
            .thenThrow(const NotFoundFailure('Task not found'));
        return TaskDetailsBloc(
          tasksRepository: tasksRepository,
          projectsRepository: projectsRepository,
          activityRepository: activityRepository,
        );
      },
      act: (bloc) => bloc.add(const TaskDetailsRequested('t-restricted')),
      verify: (bloc) {
        expect(bloc.state.status, TaskDetailsStatus.failure);
        expect(bloc.state.isNotFound, isTrue);
        expect(bloc.state.task, isNull);
      },
    );
  });
}
