import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/services/error_reporter.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required ErrorReporter errorReporter,
  }) : _remote = remote,
       _errorReporter = errorReporter;

  final AuthRemoteDataSource _remote;
  final ErrorReporter _errorReporter;

  @override
  Stream<AppUser?> get authStateChanges => _remote.authStateChanges;

  @override
  AppUser? get currentUser => _remote.currentUser;

  @override
  Future<Either<Failure, AppUser>> signIn({
    required String email,
    required String password,
  }) => _run(
    () => _remote.signIn(email: email, password: password),
    onSuccess: (user) => _errorReporter.setUserId(user.uid),
  );

  @override
  Future<Either<Failure, AppUser>> signUp({
    required String name,
    required String email,
    required String password,
  }) => _run(
    () => _remote.signUp(name: name, email: email, password: password),
    onSuccess: (user) => _errorReporter.setUserId(user.uid),
  );

  @override
  Future<Either<Failure, Unit>> signOut() => _run(() async {
    await _remote.signOut();
    await _errorReporter.setUserId(null);
    return unit;
  });

  Future<Either<Failure, T>> _run<T>(
    Future<T> Function() action, {
    Future<void> Function(T value)? onSuccess,
  }) async {
    try {
      final result = await action();
      await onSuccess?.call(result);
      return Right(result);
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message, code: e.code));
    } catch (e, st) {
      await _errorReporter.recordError(e, st, reason: 'auth');
      return const Left(UnexpectedFailure());
    }
  }
}
