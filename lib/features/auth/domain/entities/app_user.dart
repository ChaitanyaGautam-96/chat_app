import 'package:equatable/equatable.dart';

/// The signed-in user, decoupled from Firebase's `User` type so nothing
/// outside the auth data layer needs to import `firebase_auth`.
class AppUser extends Equatable {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;

  @override
  List<Object?> get props => [uid, email, displayName, photoUrl];
}
