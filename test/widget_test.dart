import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow_mobile/app/dependency_injection.dart';
import 'package:taskflow_mobile/app/router.dart';
import 'package:taskflow_mobile/app/widgets/glass_bottom_nav_bar.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/theme/app_theme.dart';
import 'package:taskflow_mobile/core/widgets/member_avatar_row.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/status_priority_chips.dart';
import 'package:taskflow_mobile/features/projects/presentation/widgets/project_card.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/auth/data/repositories/auth_repository.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:taskflow_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:taskflow_mobile/features/auth/presentation/pages/register_organisation_page.dart';
import 'package:taskflow_mobile/features/auth/presentation/pages/register_page.dart';
import 'package:taskflow_mobile/features/comments/data/models/comment_model.dart';
import 'package:taskflow_mobile/features/comments/data/repositories/comments_repository.dart';
import 'package:taskflow_mobile/features/comments/presentation/bloc/comments_bloc.dart';
import 'package:taskflow_mobile/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/widgets/dashboard_charts.dart';
import 'package:taskflow_mobile/features/notifications/data/repositories/notifications_repository.dart';
import 'package:taskflow_mobile/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:taskflow_mobile/features/organisations/data/models/organisation_model.dart';
import 'package:taskflow_mobile/features/organisations/data/repositories/organisation_repository.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';
import 'package:taskflow_mobile/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:taskflow_mobile/features/profile/presentation/pages/profile_page.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/project_details_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:taskflow_mobile/features/projects/presentation/pages/project_details_page.dart';
import 'package:taskflow_mobile/features/projects/presentation/pages/projects_page.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/data/repositories/tasks_repository.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/task_details_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/pages/task_details_page.dart';
import 'package:taskflow_mobile/features/tasks/presentation/widgets/task_card.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockProjectsRepository extends Mock implements ProjectsRepository {}

class MockTasksRepository extends Mock implements TasksRepository {}

class MockActivityRepository extends Mock implements ActivityRepository {}

class MockCommentsRepository extends Mock implements CommentsRepository {}

class MockNotificationsRepository extends Mock
    implements NotificationsRepository {}

class MockOrganisationRepository extends Mock
    implements OrganisationRepository {}

class MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  testWidgets('ErrorStateView renders message and triggers retry', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorStateView(
            message: 'Network down',
            onRetry: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.text('Network down'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });

  testWidgets('EmptyStateView renders action button', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyStateView(
            title: 'No projects',
            message: 'Create a project to begin.',
            actionLabel: 'Create Project',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('No projects'), findsOneWidget);
    await tester.tap(find.text('Create Project'));
    expect(tapped, isTrue);
  });

  testWidgets('StatusChip and PriorityChip display accessible text labels',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              StatusChip(status: TaskStatus.inProgress),
              PriorityChip(priority: TaskPriority.high),
            ],
          ),
        ),
      ),
    );

    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
  });

  testWidgets('TaskCard renders task title, project, status, priority, assignee',
      (tester) async {
    final task = TaskModel(
      id: 't1',
      title: 'Implement REST client',
      project: const ProjectSummaryModel(
        id: 'p1',
        name: 'TaskFlow App',
        color: '#4F7DF3',
      ),
      createdBy: const UserSummaryModel(
        id: 'u1',
        name: 'Alex Morgan',
        email: 'alex@example.com',
      ),
      assignedTo: const UserSummaryModel(
        id: 'u2',
        name: 'Sam Lee',
        email: 'sam@example.com',
      ),
      status: TaskStatus.todo,
      priority: TaskPriority.medium,
      createdAt: DateTime.utc(2026, 11, 30),
      updatedAt: DateTime.utc(2026, 11, 30),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TaskCard(task: task, onTap: () {}),
        ),
      ),
    );

    expect(find.text('Implement REST client'), findsOneWidget);
    expect(find.text('TaskFlow App'), findsOneWidget);
    expect(find.text('To do'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('SL'), findsOneWidget);
  });

  testWidgets('LoginPage validates empty fields before submitting',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => AuthBloc(authRepository: MockAuthRepository()),
          child: const LoginPage(),
        ),
      ),
    );

    final signInButton = find.widgetWithText(ElevatedButton, 'Sign in');
    await tester.ensureVisible(signInButton);
    await tester.tap(signInButton);
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('StatusDonutChart handles zero-data and populated states',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatusDonutChart(distribution: []),
        ),
      ),
    );
    expect(find.text('No task status data yet.'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatusDonutChart(
            distribution: [
              TaskDistributionModel(label: 'To do', count: 3),
              TaskDistributionModel(label: 'Completed', count: 5),
            ],
          ),
        ),
      ),
    );
    expect(find.text('To do (3)'), findsOneWidget);
    expect(find.text('Completed (5)'), findsOneWidget);
  });

  testWidgets('RegisterPage defaults role to user and submits selected admin role',
      (tester) async {
    final mockRepo = MockAuthRepository();
    registerFallbackValue(
      const RegisterRequestModel(
        name: 'Test',
        email: 't@e.com',
        password: 'Password123',
        organisationId: 'org1',
      ),
    );
    when(() => mockRepo.register(any())).thenAnswer((_) async => null);

    final testOrg = OrganisationModel(
      id: 'org1',
      name: 'Acme Corp',
      workType: WorkType.itSoftware,
      location: const LocationModel(
        city: 'Bengaluru',
        state: 'Karnataka',
        country: 'India',
      ),
    );

    final router = GoRouter(
      initialLocation: '/register',
      routes: [
        GoRoute(
          path: '/register',
          builder: (_, _) => BlocProvider(
            create: (_) => AuthBloc(authRepository: mockRepo),
            child: RegisterPage(initialOrganisations: [testOrg]),
          ),
        ),
        GoRoute(
          path: '/login',
          builder: (_, _) => const Scaffold(body: Text('Login')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    expect(find.text('User'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Acme Corp'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Alex Morgan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'alex@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'Password123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      'Password123',
    );

    final orgOption = find.text('Acme Corp');
    await tester.ensureVisible(orgOption);
    await tester.tap(orgOption);
    await tester.pump();

    final adminOption = find.byWidgetPredicate(
      (w) => w is Radio<UserRole> && w.value == UserRole.admin,
    );
    await tester.ensureVisible(adminOption);
    await tester.tap(adminOption);
    await tester.pump();

    final submitBtn = find.widgetWithText(ElevatedButton, 'Create account');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();

    final captured =
        verify(() => mockRepo.register(captureAny())).captured.single
            as RegisterRequestModel;
    expect(captured.role, UserRole.admin);
    expect(captured.organisationId, 'org1');
    expect(captured.toJson()['role'], 'admin');
    expect(captured.toJson()['organisationId'], 'org1');
  });

  testWidgets('LoginPage includes Register Organisation navigation action',
      (tester) async {
    final mockRepo = MockAuthRepository();
    final router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, _) => BlocProvider(
            create: (_) => AuthBloc(authRepository: mockRepo),
            child: const LoginPage(),
          ),
        ),
        GoRoute(
          path: '/register-organisation',
          builder: (_, _) => BlocProvider(
            create: (_) => AuthBloc(authRepository: mockRepo),
            child: const RegisterOrganisationPage(),
          ),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(find.text('Register Organisation'), findsOneWidget);

    await tester.tap(find.text('Register Organisation'));
    await tester.pumpAndSettle();

    expect(find.text('Organisation Details'), findsOneWidget);
    expect(find.text('Organisation Admin Account'), findsOneWidget);
  });

  testWidgets('ProjectsPage displays org name and gates FAB by isAdmin',
      (tester) async {
    final mockAuthRepo = MockAuthRepository();
    final mockProjectsRepo = MockProjectsRepository();
    final mockNotifsRepo = MockNotificationsRepository();

    when(
      () => mockProjectsRepo.getProjects(
        page: any(named: 'page'),
        limit: any(named: 'limit'),
        search: any(named: 'search'),
        status: any(named: 'status'),
        sort: any(named: 'sort'),
      ),
    ).thenAnswer(
      (_) async => PaginatedResponse(
        items: const [],
        meta: PaginationMeta.empty(),
      ),
    );
    when(
      () => mockNotifsRepo.getUnreadCount(
        recipientId: any(named: 'recipientId'),
      ),
    ).thenAnswer((_) async => 0);

    final regularUser = UserModel(
      id: 'u1',
      name: 'Sam User',
      email: 'sam@acme.com',
      role: UserRole.user,
      organisationId: 'org1',
      organisation: const OrganisationSummaryModel(id: 'org1', name: 'Acme Corp'),
      createdAt: DateTime.utc(2026, 11, 30),
    );
    final adminUser = UserModel(
      id: 'u1',
      name: 'Sam User',
      email: 'sam@acme.com',
      role: UserRole.orgAdmin,
      organisationId: 'org1',
      organisation: const OrganisationSummaryModel(id: 'org1', name: 'Acme Corp'),
      createdAt: DateTime.utc(2026, 11, 30),
    );
    final authBloc = AuthBloc(authRepository: mockAuthRepo);
    addTearDown(authBloc.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider(
            create: (_) => ProjectsBloc(projectsRepository: mockProjectsRepo),
          ),
          BlocProvider(
            create: (_) =>
                NotificationsBloc(notificationsRepository: mockNotifsRepo),
          ),
        ],
        child: const MaterialApp(home: ProjectsPage()),
      ),
    );
    authBloc.add(SessionUserUpdated(regularUser));
    await tester.pump();
    await tester.pump();

    expect(find.text('Acme Corp'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    authBloc.add(SessionUserUpdated(adminUser));
    await tester.pump();
    await tester.pump();

    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('ProjectDetailsPage handles 404 access loss gracefully',
      (tester) async {
    final mockAuthRepo = MockAuthRepository();
    final mockProjectsRepo = MockProjectsRepository();
    final mockTasksRepo = MockTasksRepository();
    final mockActivityRepo = MockActivityRepository();

    when(() => mockProjectsRepo.getProjectById('p-restricted'))
        .thenThrow(const NotFoundFailure('Project not found'));
    when(
      () => mockTasksRepo.getTasks(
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
      () => mockActivityRepo.getActivity(
        projectId: 'p-restricted',
        limit: any(named: 'limit'),
      ),
    ).thenAnswer(
      (_) async => PaginatedResponse<ActivityLogModel>(
        items: const [],
        meta: PaginationMeta.empty(),
      ),
    );

    final authBloc = AuthBloc(authRepository: mockAuthRepo);
    addTearDown(authBloc.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider(
            create: (_) => ProjectsBloc(projectsRepository: mockProjectsRepo),
          ),
          BlocProvider(
            create: (_) => ProjectDetailsBloc(
              projectsRepository: mockProjectsRepo,
              tasksRepository: mockTasksRepo,
              activityRepository: mockActivityRepo,
            ),
          ),
        ],
        child: const MaterialApp(
          home: ProjectDetailsPage(projectId: 'p-restricted'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Project unavailable'), findsOneWidget);
    expect(find.text('Back to Projects'), findsOneWidget);
  });

  testWidgets('TaskDetailsPage handles 404 access loss gracefully',
      (tester) async {
    final mockAuthRepo = MockAuthRepository();
    final mockProjectsRepo = MockProjectsRepository();
    final mockTasksRepo = MockTasksRepository();
    final mockActivityRepo = MockActivityRepository();
    final mockCommentsRepo = MockCommentsRepository();

    when(() => mockTasksRepo.getTaskById('t-restricted'))
        .thenThrow(const NotFoundFailure('Task not found'));
    when(() => mockCommentsRepo.getComments('t-restricted')).thenAnswer(
      (_) async => PaginatedResponse<CommentModel>(
        items: const [],
        meta: PaginationMeta.empty(),
      ),
    );

    final authBloc = AuthBloc(authRepository: mockAuthRepo);
    addTearDown(authBloc.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider(
            create: (_) => TasksBloc(tasksRepository: mockTasksRepo),
          ),
          BlocProvider(
            create: (_) => TaskDetailsBloc(
              tasksRepository: mockTasksRepo,
              projectsRepository: mockProjectsRepo,
              activityRepository: mockActivityRepo,
            ),
          ),
          BlocProvider(
            create: (_) => CommentsBloc(commentsRepository: mockCommentsRepo),
          ),
        ],
        child: const MaterialApp(
          home: TaskDetailsPage(taskId: 't-restricted'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Task unavailable'), findsOneWidget);
    expect(find.text('Back to Tasks'), findsOneWidget);
  });

  testWidgets('Theme applies light card bg, dark medium priority, and light selected tab text',
      (tester) async {
    expect(AppTheme.light.cardTheme.color, AppColors.bg);
    expect(AppColors.priorityMedium, AppColors.dark);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: FilterChip(
            label: const Text('All'),
            selected: true,
            showCheckmark: false,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(
      find.descendant(
        of: find.text('All'),
        matching: find.byType(RichText),
      ),
    );
    expect(richText.text.style?.color, AppColors.bg);
  });

  test('extractMemberInitials handles multi-word, single-word, and empty names',
      () {
    expect(extractMemberInitials('Alice Morgan'), 'AM');
    expect(extractMemberInitials('Mary Jane Watson'), 'MW');
    expect(extractMemberInitials('Alex'), 'AL');
    expect(extractMemberInitials('R'), 'R');
    expect(extractMemberInitials('   '), '?');
    expect(extractMemberInitials(null), '?');
  });

  testWidgets('ProjectCard renders member initials and +N overflow without overflow error',
      (tester) async {
    final members = [
      const ProjectMemberModel(
        user: UserSummaryModel(id: '1', name: 'Alice Morgan', email: 'a@x.com'),
      ),
      const ProjectMemberModel(
        user: UserSummaryModel(id: '2', name: 'Maya', email: 'm@x.com'),
      ),
      const ProjectMemberModel(
        user: UserSummaryModel(id: '3', name: 'Riya Singh', email: 'r@x.com'),
      ),
      const ProjectMemberModel(
        user: UserSummaryModel(id: '4', name: 'S', email: 's@x.com'),
      ),
      const ProjectMemberModel(
        user: UserSummaryModel(id: '5', name: '', email: 'd@x.com'),
      ),
      const ProjectMemberModel(
        user: UserSummaryModel(id: '6', name: 'Karan Mehta', email: 'k@x.com'),
      ),
      const ProjectMemberModel(
        user: UserSummaryModel(id: '7', name: 'Neha Jain', email: 'n@x.com'),
      ),
    ];

    final project = ProjectModel(
      id: 'p1',
      name: 'Peach Rollout',
      owner: members.first.user,
      members: members,
      taskCount: 12,
      completedTaskCount: 6,
      createdAt: DateTime.utc(2026, 12, 2),
      updatedAt: DateTime.utc(2026, 12, 2),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: ProjectCard(project: project, onTap: () {}),
          ),
        ),
      ),
    );

    expect(find.text('7 members'), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);
    expect(find.text('MA'), findsOneWidget);
    expect(find.text('RS'), findsOneWidget);
    expect(find.text('S'), findsOneWidget);
    expect(find.text('+3'), findsOneWidget);
  });

  testWidgets('GlassBottomNavBar renders pill frosted bar with applied Slate theme',
      (tester) async {
    var tappedIndex = -1;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: GlassBottomNavBar(
            selectedIndex: 1,
            onDestinationSelected: (idx) => tappedIndex = idx,
            items: const [
              GlassNavItem(
                icon: Icons.folder_outlined,
                selectedIcon: Icons.folder,
                label: 'Projects',
              ),
              GlassNavItem(
                icon: Icons.check_box_outlined,
                selectedIcon: Icons.check_box,
                label: 'My Tasks',
              ),
              GlassNavItem(
                icon: Icons.notifications_outlined,
                selectedIcon: Icons.notifications,
                label: 'Alerts',
                badgeCount: 2,
              ),
              GlassNavItem(
                icon: Icons.person_outline,
                selectedIcon: Icons.person,
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Projects'), findsOneWidget);
    expect(find.text('My Tasks'), findsOneWidget);
    expect(find.text('Alerts'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    final activeLabel = tester.widget<Text>(find.text('My Tasks'));
    expect(activeLabel.style?.color, AppColors.bg);

    final inactiveLabel = tester.widget<Text>(find.text('Projects'));
    expect(inactiveLabel.style?.color, AppColors.secondary);

    await tester.tap(find.text('Profile'));
    expect(tappedIndex, 3);
  });

  testWidgets(
      'ProfilePage organisation sheet keeps TextEditingControllers alive until exit animation finishes',
      (tester) async {
    registerFallbackValue(
      const OrganisationUpdateRequest(
        name: 'Acme',
        description: '',
        location: LocationModel(city: 'City', state: 'State', country: 'US'),
        workType: WorkType.itSoftware,
        industry: 'IT',
      ),
    );
    final authRepo = MockAuthRepository();
    final orgRepo = MockOrganisationRepository();
    final profileRepo = MockProfileRepository();
    addTearDown(() async => sl.reset());

    const org = OrganisationModel(
      id: 'org1',
      name: 'Acme Org',
      description: 'Desc',
      location: LocationModel(city: 'NYC', state: 'NY', country: 'US'),
      workType: WorkType.itSoftware,
      industry: 'Tech',
    );
    final user = UserModel(
      id: 'u1',
      name: 'Alex Admin',
      email: 'alex@acme.com',
      role: UserRole.orgAdmin,
      organisationId: 'org1',
      organisation: const OrganisationSummaryModel(id: 'org1', name: 'Acme Org'),
      createdAt: DateTime.utc(2026, 12, 1),
    );

    when(() => authRepo.hasToken()).thenAnswer((_) async => true);
    when(() => authRepo.getCurrentUser()).thenAnswer((_) async => user);
    when(() => profileRepo.getProfile()).thenAnswer((_) async => user);
    when(() => orgRepo.getOrganisationById('org1')).thenAnswer((_) async => org);
    when(() => orgRepo.updateOrganisation('org1', any()))
        .thenAnswer((_) async => org);

    await sl.reset();
    sl.registerSingleton<OrganisationRepository>(orgRepo);
    sl.registerSingleton<ProfileRepository>(profileRepo);

    final authBloc = AuthBloc(authRepository: authRepo)..add(const AppStarted());
    addTearDown(authBloc.close);
    await tester.pump();
    await tester.pump();

    final viewInsetsNotifier = ValueNotifier<double>(0);
    addTearDown(viewInsetsNotifier.dispose);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<ProfileBloc>(
            create: (_) => ProfileBloc(profileRepository: profileRepo),
          ),
        ],
        child: ValueListenableBuilder<double>(
          valueListenable: viewInsetsNotifier,
          builder: (context, bottomInset, child) {
            return MediaQuery(
              data: MediaQueryData(
                size: const Size(400, 800),
                viewInsets: EdgeInsets.only(bottom: bottomInset),
              ),
              child: child!,
            );
          },
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ProfilePage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Acme Org'));
    await tester.pumpAndSettle();

    viewInsetsNotifier.value = 300;
    await tester.pump();

    await tester.ensureVisible(find.text('Save Organisation'));
    await tester.tap(find.text('Save Organisation'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    // Simulate keyboard hiding mid-exit transition
    viewInsetsNotifier.value = 180;
    await tester.pump(const Duration(milliseconds: 50));
    viewInsetsNotifier.value = 0;
    await tester.pumpAndSettle();

    expect(find.text('Save Organisation'), findsNothing);
  });

  testWidgets(
      'AppRouter transitions cleanly from ProfilePage organisation sheet to LoginPage on logout',
      (tester) async {
    final authRepo = MockAuthRepository();
    final orgRepo = MockOrganisationRepository();
    final profileRepo = MockProfileRepository();
    final projectsRepo = MockProjectsRepository();
    final notifRepo = MockNotificationsRepository();
    addTearDown(() async => sl.reset());

    const org = OrganisationModel(
      id: 'org1',
      name: 'Acme Org',
      description: 'Desc',
      location: LocationModel(city: 'NYC', state: 'NY', country: 'US'),
      workType: WorkType.itSoftware,
      industry: 'Tech',
    );
    final user = UserModel(
      id: 'u1',
      name: 'Alex Admin',
      email: 'alex@acme.com',
      role: UserRole.orgAdmin,
      organisationId: 'org1',
      organisation: const OrganisationSummaryModel(id: 'org1', name: 'Acme Org'),
      createdAt: DateTime.utc(2026, 12, 1),
    );

    when(() => authRepo.hasToken()).thenAnswer((_) async => true);
    when(() => authRepo.getCurrentUser()).thenAnswer((_) async => user);
    when(() => authRepo.logout()).thenAnswer((_) async {});
    when(() => profileRepo.getProfile()).thenAnswer((_) async => user);
    when(() => orgRepo.getOrganisationById('org1')).thenAnswer((_) async => org);
    when(
      () => projectsRepo.getProjects(
        page: any(named: 'page'),
        limit: any(named: 'limit'),
        search: any(named: 'search'),
        status: any(named: 'status'),
        sort: any(named: 'sort'),
      ),
    ).thenAnswer(
      (_) async => PaginatedResponse<ProjectModel>(
        items: const [],
        meta: PaginationMeta.empty(),
      ),
    );
    when(() => notifRepo.getUnreadCount()).thenAnswer((_) async => 0);

    await sl.reset();
    sl.registerSingleton<AuthRepository>(authRepo);
    sl.registerSingleton<OrganisationRepository>(orgRepo);
    sl.registerSingleton<ProfileRepository>(profileRepo);

    final authBloc = AuthBloc(
      authRepository: authRepo,
      organisationRepository: orgRepo,
      profileRepository: profileRepo,
    )..add(const AppStarted());
    sl.registerSingleton<AuthBloc>(authBloc);
    sl.registerFactory<ProfileBloc>(
      () => ProfileBloc(profileRepository: profileRepo),
    );
    final projectsBloc = ProjectsBloc(projectsRepository: projectsRepo);
    final notifBloc = NotificationsBloc(notificationsRepository: notifRepo);
    addTearDown(authBloc.close);
    addTearDown(projectsBloc.close);
    addTearDown(notifBloc.close);

    final router = AppRouter.create(authBloc);
    addTearDown(router.dispose);

    final viewInsetsNotifier = ValueNotifier<double>(0);
    addTearDown(viewInsetsNotifier.dispose);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<ProjectsBloc>.value(value: projectsBloc),
          BlocProvider<NotificationsBloc>.value(value: notifBloc),
        ],
        child: ValueListenableBuilder<double>(
          valueListenable: viewInsetsNotifier,
          builder: (context, bottomInset, child) {
            return MediaQuery(
              data: MediaQueryData(
                size: const Size(400, 800),
                viewInsets: EdgeInsets.only(bottom: bottomInset),
              ),
              child: child!,
            );
          },
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Profile branch via GlassBottomNavBar and open org sheet
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Acme Org'));
    await tester.pumpAndSettle();

    viewInsetsNotifier.value = 280;
    await tester.pump();

    // Session expires while sheet is open and keyboard closes during redirect
    authBloc.add(const SessionExpired());
    await tester.pump();
    viewInsetsNotifier.value = 0;
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
  });
}
