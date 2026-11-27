import 'package:equatable/equatable.dart';

/// A failure is a domain-level description of something that went wrong.
/// Repositories return `Either<Failure, T>` instead of throwing.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode});

  final int? statusCode;

  @override
  List<Object?> get props => [message, statusCode];
}

final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'No internet connection. Please check your network.',
  ]);
}

final class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Could not read data from the device.']);
}

final class AuthFailure extends Failure {
  const AuthFailure(super.message, {this.code});

  final String? code;

  @override
  List<Object?> get props => [message, code];
}

final class FirestoreFailure extends Failure {
  const FirestoreFailure(super.message, {this.code});

  final String? code;

  @override
  List<Object?> get props => [message, code];
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([
    super.message = 'Something went wrong. Please try again.',
  ]);
}
