import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/app_user.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// `AuthBloc`'s single state, rather than a sealed hierarchy — every screen
/// that cares about auth needs to react to [status] first ("show a
/// spinner / show login / show the app") and [isSubmitting]/[failure]
/// second, and a single class with both makes that combination trivial to
/// express instead of pattern-matching a cross product of state classes.
class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isSubmitting = false,
    this.failure,
  });

  final AuthStatus status;
  final AppUser? user;
  final bool isSubmitting;
  final Failure? failure;

  AuthState copyWith({
    AuthStatus? status,
    AppUser? user,
    bool clearUser = false,
    bool? isSubmitting,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, user, isSubmitting, failure];
}
