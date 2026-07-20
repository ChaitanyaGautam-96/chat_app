import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/core/error/failures.dart';
import 'package:chat_app/features/auth/domain/entities/app_user.dart';
import 'package:chat_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:chat_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chat_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:chat_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository authRepository;

  const user = AppUser(uid: 'u1', email: 'a@b.com', displayName: 'Alice');

  setUp(() {
    authRepository = MockAuthRepository();
  });

  group('AuthSubscriptionRequested', () {
    blocTest<AuthBloc, AuthState>(
      'emits authenticated once the repository stream reports a user',
      setUp: () {
        when(
          () => authRepository.authStateChanges(),
        ).thenAnswer((_) => Stream.value(user));
      },
      build: () => AuthBloc(authRepository: authRepository),
      act: (bloc) => bloc.add(const AuthSubscriptionRequested()),
      expect: () => [
        const AuthState(status: AuthStatus.authenticated, user: user),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits unauthenticated when the repository stream reports null',
      setUp: () {
        when(
          () => authRepository.authStateChanges(),
        ).thenAnswer((_) => Stream.value(null));
      },
      build: () => AuthBloc(authRepository: authRepository),
      act: (bloc) => bloc.add(const AuthSubscriptionRequested()),
      expect: () => [const AuthState(status: AuthStatus.unauthenticated)],
    );
  });

  group('SignInWithEmailRequested', () {
    setUp(() {
      when(
        () => authRepository.authStateChanges(),
      ).thenAnswer((_) => const Stream.empty());
    });

    blocTest<AuthBloc, AuthState>(
      'sets isSubmitting while the request is in flight, then clears it',
      setUp: () {
        when(
          () => authRepository.signInWithEmail(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) async => right(user));
      },
      build: () => AuthBloc(authRepository: authRepository),
      act: (bloc) => bloc.add(
        const SignInWithEmailRequested(email: 'a@b.com', password: 'secret1'),
      ),
      expect: () => [
        const AuthState(isSubmitting: true),
        const AuthState(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'surfaces a Failure without leaving isSubmitting stuck on true',
      setUp: () {
        when(
          () => authRepository.signInWithEmail(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenAnswer(
          (_) async => left(const AuthFailure('Incorrect email or password.')),
        );
      },
      build: () => AuthBloc(authRepository: authRepository),
      act: (bloc) => bloc.add(
        const SignInWithEmailRequested(email: 'a@b.com', password: 'wrong'),
      ),
      expect: () => [
        const AuthState(isSubmitting: true),
        const AuthState(
          failure: AuthFailure('Incorrect email or password.'),
        ),
      ],
    );
  });

  group('SignOutRequested', () {
    blocTest<AuthBloc, AuthState>(
      'delegates to the repository',
      setUp: () {
        when(
          () => authRepository.authStateChanges(),
        ).thenAnswer((_) => const Stream.empty());
        when(() => authRepository.signOut()).thenAnswer((_) async => right(unit));
      },
      build: () => AuthBloc(authRepository: authRepository),
      act: (bloc) => bloc.add(const SignOutRequested()),
      verify: (_) {
        verify(() => authRepository.signOut()).called(1);
      },
    );
  });
}
