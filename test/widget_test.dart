import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/status_priority_chips.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/auth/data/repositories/auth_repository.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:taskflow_mobile/features/auth/presentation/pages/register_page.dart';
import 'package:taskflow_mobile/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_mobile/features/dashboard/presentation/widgets/dashboard_charts.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/tasks/data/models/task_model.dart';
import 'package:taskflow_mobile/features/tasks/presentation/widgets/task_card.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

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
      ),
    );
    when(() => mockRepo.register(any())).thenAnswer((_) async => null);

    final router = GoRouter(
      initialLocation: '/register',
      routes: [
        GoRoute(
          path: '/register',
          builder: (_, _) => BlocProvider(
            create: (_) => AuthBloc(authRepository: mockRepo),
            child: const RegisterPage(),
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

    final adminOption = find.text('Admin');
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
    expect(captured.toJson()['role'], 'admin');
  });
}
