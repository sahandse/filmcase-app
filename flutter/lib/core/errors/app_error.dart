/// A simple sealed error type mirroring the Kotlin app's network error handling.
sealed class AppError {
  const AppError(this.message);
  final String message;
}

class NetworkError extends AppError {
  const NetworkError(super.message);
}

class TimeoutError extends AppError {
  const TimeoutError(super.message);
}

class ServerError extends AppError {
  const ServerError(super.message, {this.statusCode});
  final int? statusCode;
}

class UnknownError extends AppError {
  const UnknownError(super.message);
}

/// Lightweight Result wrapper.
sealed class Result<T> {
  const Result();
}

class Success<T> extends Result<T> {
  const Success(this.data);
  final T data;
}

class Failure<T> extends Result<T> {
  const Failure(this.error);
  final AppError error;
}
