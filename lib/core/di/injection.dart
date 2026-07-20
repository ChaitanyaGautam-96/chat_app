import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/notifications/data/fcm_service.dart';
import '../../features/presence/data/presence_repository_impl.dart';
import '../../features/presence/domain/presence_repository.dart';

/// This app's DI container — `get_it`, chosen instead of Riverpod's
/// provider graph since this app is meant to demonstrate Bloc/Cubit, not
/// Riverpod (that's the expense-tracker app in this portfolio). Every
/// registration below is a singleton: there's exactly one Firebase
/// connection and one instance of each repository for the app's lifetime,
/// and Blocs/Cubits (registered per-screen, not here) depend on them.
final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  getIt
    ..registerSingleton(FirebaseAuth.instance)
    ..registerSingleton(FirebaseFirestore.instance)
    ..registerSingleton(FirebaseStorage.instance)
    ..registerSingleton(FirebaseMessaging.instance)
    ..registerSingleton(GoogleSignIn.instance);

  await getIt<GoogleSignIn>().initialize();

  getIt
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        firebaseAuth: getIt(),
        firestore: getIt(),
        googleSignIn: getIt(),
      ),
    )
    ..registerLazySingleton<ChatRepository>(
      () => ChatRepositoryImpl(firestore: getIt(), storage: getIt()),
    )
    ..registerLazySingleton<PresenceRepository>(
      () => PresenceRepositoryImpl(firestore: getIt()),
    )
    ..registerLazySingleton(
      () => FcmService(messaging: getIt(), firestore: getIt()),
    );
}
