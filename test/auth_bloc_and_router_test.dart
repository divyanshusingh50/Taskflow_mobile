import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/app/router.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/auth/data/repositories/auth_repository.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_state.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository authRepository;

  final testUser = UserModel(
    id: 'u1',
    name: 'Alex Morgan',
    email: 'alex@example.com',
    createdAt: DateTime.utc(2026, 11, 30),
  );

  setUpAll(() {
    registerFallbackValue(
      const LoginRequestModel(email: 'a@b.com', password: 'password123'),
    );
  });

  setUp(() {
    authRepository = MockAuthRepository();
  });

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'emits [AuthChecking, AuthUnauthenticated] when no token exists',
      build: () {
        when(() => authRepository.hasToken()).thenAnswer((_) async => false);
        return AuthBloc(authRepository: authRepository);
      },
      act: (bloc) => bloc.add(const AppStarted()),
      expect: () => const [AuthChecking(), AuthUnauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthChecking, AuthAuthenticated] when token is valid',
      build: () {
        when(() => authRepository.hasToken()).thenAnswer((_) async => true);
        when(() => authRepository.getCurrentUser())
            .thenAnswer((_) async => testUser);
        return AuthBloc(authRepository: authRepository);
      },
      act: (bloc) => bloc.add(const AppStarted()),
      expect: () => [const AuthChecking(), AuthAuthenticated(testUser)],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthSubmitting, AuthAuthenticated] on successful login',
      build: () {
        when(() => authRepository.login(any())).thenAnswer(
          (_) async => AuthResponseModel(
            accessToken: 'jwt-token',
            user: testUser,
          ),
        );
        return AuthBloc(authRepository: authRepository);
      },
      act: (bloc) => bloc.add(
        const LoginSubmitted(
          email: 'alex@example.com',
          password: 'StrongPassword123',
        ),
      ),
      expect: () => [const AuthSubmitting(), AuthAuthenticated(testUser)],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthSubmitting, AuthFailure] on failed login',
      build: () {
        when(() => authRepository.login(any())).thenThrow(
          const UnauthorizedFailure('Invalid email or password'),
        );
        return AuthBloc(authRepository: authRepository);
      },
      act: (bloc) => bloc.add(
        const LoginSubmitted(
          email: 'alex@example.com',
          password: 'wrong',
        ),
      ),
      expect: () => const [
        AuthSubmitting(),
        AuthFailure('Invalid email or password'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthUnauthenticated] on logout',
      build: () {
        when(() => authRepository.logout()).thenAnswer((_) async {});
        return AuthBloc(authRepository: authRepository);
      },
      act: (bloc) => bloc.add(const LogoutRequested()),
      expect: () => const [AuthUnauthenticated()],
    );
  });

  group('AppRouter redirects', () {
    test('redirects AuthChecking to /splash', () {
      expect(
        AppRouter.evaluateRedirect(const AuthChecking(), RoutePaths.login),
        RoutePaths.splash,
      );
    });

    test('redirects unauthenticated user from protected route to /login', () {
      expect(
        AppRouter.evaluateRedirect(
          const AuthUnauthenticated(),
          RoutePaths.tasks,
        ),
        RoutePaths.login,
      );
    });

    test('redirects authenticated user from /login to /dashboard', () {
      expect(
        AppRouter.evaluateRedirect(
          AuthAuthenticated(testUser),
          RoutePaths.login,
        ),
        RoutePaths.dashboard,
      );
    });

    test('allows authenticated user to stay on /tasks', () {
      expect(
        AppRouter.evaluateRedirect(
          AuthAuthenticated(testUser),
          RoutePaths.tasks,
        ),
        isNull,
      );
    });
  });
}
