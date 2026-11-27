import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:npro_smart_retail/core/error/exceptions.dart';
import 'package:npro_smart_retail/core/error/failures.dart';
import 'package:npro_smart_retail/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:npro_smart_retail/features/auth/domain/entities/app_user.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockAuthRemoteDataSource remote;
  late MockErrorReporter reporter;
  late AuthRepositoryImpl repository;

  const user = AppUser(uid: 'u1', email: 'a@b.com', displayName: 'Amrut');

  setUp(() {
    remote = MockAuthRemoteDataSource();
    reporter = silentErrorReporter();
    repository = AuthRepositoryImpl(remote: remote, errorReporter: reporter);
  });

  group('signIn', () {
    test('returns the user and tags Crashlytics on success', () async {
      when(() => remote.signIn(email: 'a@b.com', password: 'secret1'))
          .thenAnswer((_) async => user);

      final result = await repository.signIn(
        email: 'a@b.com',
        password: 'secret1',
      );

      expect(result, const Right<Failure, AppUser>(user));
      verify(() => reporter.setUserId('u1')).called(1);
    });

    test('maps AuthException to AuthFailure', () async {
      when(
        () => remote.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        const AuthException('Incorrect email or password.', code: 'x'),
      );

      final result = await repository.signIn(email: 'a@b.com', password: 'x');

      expect(
        result,
        const Left<Failure, AppUser>(
          AuthFailure('Incorrect email or password.', code: 'x'),
        ),
      );
      verifyNever(() => reporter.setUserId(any()));
    });

    test('reports unexpected errors and returns UnexpectedFailure', () async {
      when(
        () => remote.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(StateError('boom'));

      final result = await repository.signIn(email: 'a@b.com', password: 'x');

      expect(result.getLeft().toNullable(), isA<UnexpectedFailure>());
      verify(() => reporter.recordError(any(), any(), reason: 'auth'))
          .called(1);
    });
  });

  test('signUp forwards name, email and password', () async {
    when(
      () => remote.signUp(name: 'Amrut', email: 'a@b.com', password: 'abc123'),
    ).thenAnswer((_) async => user);

    final result = await repository.signUp(
      name: 'Amrut',
      email: 'a@b.com',
      password: 'abc123',
    );

    expect(result.isRight(), isTrue);
  });

  test('signOut clears the Crashlytics user', () async {
    when(() => remote.signOut()).thenAnswer((_) async {});

    final result = await repository.signOut();

    expect(result, const Right<Failure, Unit>(unit));
    verify(() => reporter.setUserId(null)).called(1);
  });
}
