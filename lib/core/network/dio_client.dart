import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';
import '../error/exceptions.dart';

abstract final class DioClient {
  static Dio create({String baseUrl = ApiEndpoints.baseUrl}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        responseType: ResponseType.json,
        headers: const {'Accept': 'application/json'},
      ),
    );

    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: false,
          responseBody: false,
          logPrint: (message) => debugPrint(message.toString()),
        ),
      );
    }
    return dio;
  }
}

/// Converts a [DioException] into an exception understood by repositories.
Exception mapDioException(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const NetworkException(
        'The server took too long to respond. Please try again.',
      );
    case DioExceptionType.connectionError:
      return const NetworkException();
    case DioExceptionType.badResponse:
      final code = e.response?.statusCode;
      return ServerException(_messageForStatus(code), statusCode: code);
    case DioExceptionType.cancel:
      return const ServerException('Request was cancelled.');
    case DioExceptionType.badCertificate:
      return const ServerException('Secure connection could not be verified.');
    case DioExceptionType.unknown:
      return ServerException(e.message ?? 'Unexpected server error.');
  }
}

String _messageForStatus(int? code) => switch (code) {
  400 => 'Invalid request.',
  401 || 403 => 'You are not allowed to access this resource.',
  404 => 'The requested item was not found.',
  429 => 'Too many requests. Please wait a moment.',
  final int c when c >= 500 => 'Server is unavailable right now. Try later.',
  _ => 'Unexpected server response ($code).',
};
