import 'package:equatable/equatable.dart';

/// Typed failure surfaced from the data layer to the UI.
///
/// Repositories never throw for expected error conditions — they return
/// `Either<Failure, T>` (fpdart) so the presentation layer is forced to
/// handle the failure case explicitly instead of relying on a try/catch
/// that could silently swallow it.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection.']);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message);
}
