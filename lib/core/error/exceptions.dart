/// Exceptions are thrown by the data layer (data sources) and converted into
/// [Failure]s by repositories, so the domain and presentation layers never
/// deal with raw platform exceptions.
library;

class ServerException implements Exception {
  const ServerException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'ServerException($statusCode): $message';
}

class NetworkException implements Exception {
  const NetworkException([this.message = 'No internet connection.']);

  final String message;

  @override
  String toString() => 'NetworkException: $message';
}

class CacheException implements Exception {
  const CacheException([this.message = 'Local storage error.']);

  final String message;

  @override
  String toString() => 'CacheException: $message';
}

class AuthException implements Exception {
  const AuthException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'AuthException($code): $message';
}

class FirestoreException implements Exception {
  const FirestoreException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'FirestoreException($code): $message';
}
