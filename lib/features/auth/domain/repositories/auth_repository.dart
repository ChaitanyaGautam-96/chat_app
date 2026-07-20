import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/app_user.dart';

abstract class AuthRepository {
  /// Emits the current user on every sign-in/sign-out, and `null` when
  /// signed out. This is what `AuthBloc` subscribes to — it's the single
  /// source of truth for "is anyone signed in right now."
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  Future<Either<Failure, AppUser>> signInWithEmail({
    required String email,
    required String password,
  });

  Future<Either<Failure, AppUser>> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  });

  Future<Either<Failure, AppUser>> signInWithGoogle();

  Future<Either<Failure, Unit>> signOut();
}
