/// Every error the UI can show. Repositories turn low-level exceptions
/// (dio, drift) into one of these, so screens never see a `DioException`.
///
/// The class is sealed: a `switch` over it must handle every case, and the
/// compiler reports a missing one.
sealed class AppFailure implements Exception {
  const AppFailure();
}

/// No connection, timeout or DNS failure.
final class NetworkFailure extends AppFailure {
  const NetworkFailure();

  @override
  String toString() => 'NetworkFailure';
}

/// The server answered with an error status code.
final class ServerFailure extends AppFailure {
  const ServerFailure(this.statusCode);

  final int? statusCode;

  @override
  String toString() => 'ServerFailure($statusCode)';
}

/// The requested item does not exist (for example an unknown meal id).
final class NotFoundFailure extends AppFailure {
  const NotFoundFailure();

  @override
  String toString() => 'NotFoundFailure';
}

/// Anything else. Keeps the original error for debugging.
final class UnknownFailure extends AppFailure {
  const UnknownFailure(this.error);

  final Object error;

  @override
  String toString() => 'UnknownFailure($error)';
}
