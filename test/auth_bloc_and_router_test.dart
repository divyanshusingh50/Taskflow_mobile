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
import 'package:taskflow_mobile/features/organisations/data/models/organisation_model.dart';
import 'package:taskflow_mobile/features/organisations/data/repositories/organisation_repository.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';
import 'package:taskflow_mobile/core/models/enums.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockOrganisationRepository extends Mock
    implements OrganisationRepository {}

class MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late MockAuthRepository authRepository;
  late MockOrganisationRepository organisationRepository;
  late MockProfileRepository profileRepository;

  final testUser = UserModel(
    id: 'u1',
    name: 'Alex Morgan',
    email: 'alex@example.com',
    role: UserRole.orgAdmin,
    organisationId: 'org1',
    createdAt: DateTime.utc(2026, 11, 30),
  );

  setUpAll(() {
    registerFallbackValue(
      const LoginRequestModel(email: 'a@b.com', password: 'password123'),
    );
    registerFallbackValue(
      const OrganisationRegisterRequest(
        name: 'Acme',
        description: 'Desc',
        location: LocationModel(
          city: 'City',
          state: 'State',
          country: 'Country',
        ),
        workType: WorkType.itSoftware,
        industry: 'Software',
        admin: OrganisationAdminPayload(
          name: 'Admin',
          email: 'a@acme.com',
          password: 'Password123',
        ),
      ),
    );
  });

  setUp(() {
    authRepository = MockAuthRepository();
    organisationRepository = MockOrganisationRepository();
    profileRepository = MockProfileRepository();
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
      'emits [AuthUnauthenticated] and clears profile cache on logout',
      build: () {
        when(() => authRepository.logout()).thenAnswer((_) async {});
        when(() => profileRepository.clearCache()).thenReturn(null);
        return AuthBloc(
          authRepository: authRepository,
          profileRepository: profileRepository,
        );
      },
      act: (bloc) => bloc.add(const LogoutRequested()),
      expect: () => const [AuthUnauthenticated()],
      verify: (_) {
        verify(() => profileRepository.clearCache()).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthSubmitting, AuthAuthenticated] on organisation registration',
      build: () {
        when(() => organisationRepository.registerOrganisation(any()))
            .thenAnswer(
          (_) async => OrganisationRegisterResult(
            organisation: const OrganisationModel(id: 'org1', name: 'Acme'),
            user: testUser,
            accessToken: 'jwt-org',
          ),
        );
        when(() => profileRepository.clearCache()).thenReturn(null);
        return AuthBloc(
          authRepository: authRepository,
          organisationRepository: organisationRepository,
          profileRepository: profileRepository,
        );
      },
      act: (bloc) => bloc.add(
        const OrganisationRegistrationSubmitted(
          OrganisationRegisterRequest(
            name: 'Acme',
            description: 'Desc',
            location: LocationModel(
              city: 'Bengaluru',
              state: 'KA',
              country: 'India',
            ),
            workType: WorkType.itSoftware,
            industry: 'SaaS',
            admin: OrganisationAdminPayload(
              name: 'Alex Morgan',
              email: 'alex@example.com',
              password: 'Password123',
            ),
          ),
        ),
      ),
      expect: () => [const AuthSubmitting(), AuthAuthenticated(testUser)],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthSubmitting, AuthRegistrationCompleted] when org registration has empty token',
      build: () {
        when(() => organisationRepository.registerOrganisation(any()))
            .thenAnswer(
          (_) async => OrganisationRegisterResult(
            organisation: const OrganisationModel(id: 'org1', name: 'Acme'),
            user: testUser,
            accessToken: '',
          ),
        );
        when(() => profileRepository.clearCache()).thenReturn(null);
        return AuthBloc(
          authRepository: authRepository,
          organisationRepository: organisationRepository,
          profileRepository: profileRepository,
        );
      },
      act: (bloc) => bloc.add(
        const OrganisationRegistrationSubmitted(
          OrganisationRegisterRequest(
            name: 'Acme',
            description: 'Desc',
            location: LocationModel(
              city: 'Bengaluru',
              state: 'KA',
              country: 'India',
            ),
            workType: WorkType.itSoftware,
            industry: 'SaaS',
            admin: OrganisationAdminPayload(
              name: 'Alex Morgan',
              email: 'alex@example.com',
              password: 'Password123',
            ),
          ),
        ),
      ),
      expect: () => const [
        AuthSubmitting(),
        AuthRegistrationCompleted(
          'Organisation registered successfully. Please sign in.',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'ignores SessionExpired when not authenticated',
      build: () => AuthBloc(
        authRepository: authRepository,
        profileRepository: profileRepository,
      ),
      seed: () => const AuthSubmitting(),
      act: (bloc) => bloc.add(const SessionExpired()),
      expect: () => const <AuthState>[],
    );
  });

  group('AppRouter redirects', () {
    test('allows unauthenticated user on /register-organisation', () {
      expect(
        AppRouter.evaluateRedirect(
          const AuthUnauthenticated(),
          RoutePaths.registerOrganisation,
        ),
        isNull,
      );
    });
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

    test('redirects authenticated user from /login to /projects', () {
      expect(
        AppRouter.evaluateRedirect(
          AuthAuthenticated(testUser),
          RoutePaths.login,
        ),
        RoutePaths.projects,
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
