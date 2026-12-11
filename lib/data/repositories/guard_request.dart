import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/error/app_failure.dart';

/// Runs a network call and turns every exception into an [AppFailure], so
/// nothing above the repository layer ever sees a `DioException`.
Future<T> guardRequest<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on AppFailure {
    rethrow;
  } on DioException catch (e) {
    throw mapDioException(e);
  } on SocketException {
    throw const NetworkFailure();
  } catch (e) {
    throw UnknownFailure(e);
  }
}

AppFailure mapDioException(DioException e) {
  return switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.connectionError => const NetworkFailure(),
    DioExceptionType.badResponse => switch (e.response?.statusCode) {
      404 => const NotFoundFailure(),
      final code => ServerFailure(code),
    },
    DioExceptionType.unknown when e.error is SocketException =>
      const NetworkFailure(),
    _ => UnknownFailure(e),
  };
}
