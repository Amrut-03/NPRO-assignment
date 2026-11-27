import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/error/failures.dart';
import 'package:npro_smart_retail/core/usecase/usecase.dart';
import 'package:npro_smart_retail/features/auth/domain/entities/app_user.dart';
import 'package:npro_smart_retail/features/auth/domain/usecases/auth_usecases.dart';
import 'package:npro_smart_retail/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:npro_smart_retail/features/auth/presentation/bloc/auth_form_cubit.dart';

import '../../../helpers/mocks.dart';

void main() {
  const user = AppUser(uid: 'u1', email: 'a@b.com');

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const SignInParams(email: '', password: ''));
    registerFallbackValue(
      const SignUpParams(name: '', email: '', password: ''),
    );
  });

  group('AuthBloc', () {
    late MockWatchAuthState watchAuthState;
    late MockSignOut signOut;

    setUp(() {
      watchAuthState = MockWatchAuthState();
      signOut = MockSignOut();
    });

    AuthBloc build() =>
        AuthBloc(watchAuthState: watchAuthState, signOut: signOut);

    test('initial state is unknown', () {
      expect(build().state, const AuthState.unknown());
    });

    blocTest<AuthBloc, AuthState>(
      'follows the auth stream (session restore, then logout)',
      setUp: () =>
          when(() => watchAuthState(any()))
              .thenAnswer((_) => Stream.fromIterable([user, null])),
      build: build,
      act: (bloc) => bloc.add(const AuthSubscriptionRequested()),
      expect: () => const [
        AuthState.authenticated(user),
        AuthState.unauthenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'calls sign out on logout request',
      setUp: () =>
          when(() => signOut(any())).thenAnswer((_) async => const Right(unit)),
      build: build,
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => const <AuthState>[],
      verify: (_) => verify(() => signOut(const NoParams())).called(1),
    );
  });

  group('LoginCubit', () {
    late MockSignIn signIn;

    setUp(() => signIn = MockSignIn());

    blocTest<LoginCubit, AuthFormState>(
      'emits submitting then success',
      setUp: () =>
          when(() => signIn(any())).thenAnswer((_) async => const Right(user)),
      build: () => LoginCubit(signIn),
      act: (cubit) => cubit.submit(email: 'a@b.com', password: 'abc123'),
      expect: () => const [
        AuthFormState(status: FormStatus.submitting),
        AuthFormState(status: FormStatus.success),
      ],
    );

    blocTest<LoginCubit, AuthFormState>(
      'emits failure with the error message',
      setUp: () => when(() => signIn(any())).thenAnswer(
        (_) async => const Left(AuthFailure('Incorrect email or password.')),
      ),
      build: () => LoginCubit(signIn),
      act: (cubit) => cubit.submit(email: 'a@b.com', password: 'bad'),
      expect: () => const [
        AuthFormState(status: FormStatus.submitting),
        AuthFormState(
          status: FormStatus.failure,
          errorMessage: 'Incorrect email or password.',
        ),
      ],
    );
  });

  group('RegisterCubit', () {
    late MockSignUp signUp;

    setUp(() => signUp = MockSignUp());

    blocTest<RegisterCubit, AuthFormState>(
      'emits failure when email is already used',
      setUp: () => when(() => signUp(any())).thenAnswer(
        (_) async => const Left(
          AuthFailure('An account already exists with this email.'),
        ),
      ),
      build: () => RegisterCubit(signUp),
      act: (cubit) =>
          cubit.submit(name: 'Amrut', email: 'a@b.com', password: 'abc123'),
      expect: () => const [
        AuthFormState(status: FormStatus.submitting),
        AuthFormState(
          status: FormStatus.failure,
          errorMessage: 'An account already exists with this email.',
        ),
      ],
    );
  });
}
