import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../../domain/entities/app_user.dart';

/// The only place `firebase_auth`'s `User` type is allowed to leak into —
/// converts it to the framework-free [AppUser] domain entity everywhere
/// else in the app deals with.
extension AppUserMapper on fb.User {
  AppUser toAppUser() {
    return AppUser(
      uid: uid,
      email: email ?? '',
      displayName: displayName?.isNotEmpty == true ? displayName! : email ?? 'User',
      photoUrl: photoURL,
    );
  }
}
