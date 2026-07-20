# Changelog

## 2026-07-20 — Initial build

- Scaffolded the Flutter project with the full dependency set (flutter_bloc, Firebase Auth/Firestore/Storage/Messaging, get_it, fpdart, image_picker, cached_network_image, connectivity_plus).
- Built the core layer: typed `Failure` hierarchy, get_it DI container wiring Firebase SDK singletons and repositories, hand-tuned theme, shared empty/loading state widgets.
- Implemented the auth feature: email/password + Google sign-in (google_sign_in v7's `authenticate()`/`initialize()` API), `AuthBloc` subscribing once to `authStateChanges()` and re-dispatching every change as an internal event.
- Implemented the chat feature: 1:1 messaging with optimistic sends (client-generated message ids reconciled against the live Firestore window), pagination via `fetchOlderMessages`, typing indicator, read receipts, image upload via Firebase Storage, offline banner via connectivity_plus.
- Added the presence feature: Firestore-backed online/offline indicator with a staleness check (`IsRecentlyActive`, unit-tested) so a crashed session doesn't show "online" forever.
- Wired FCM: token registration, foreground notification display via flutter_local_notifications. Documented (not implemented, since it needs server-side deployment) the Cloud Function that would actually trigger a push on a new message.
- Wired the app shell: `AuthGate` switches between login and the conversations list based on `AuthBloc` state; one-time FCM/presence setup on sign-in.
- Fixed several real compile/API issues found while building against current package versions: DI registration using `registerSingleton` instead of `registerLazySingleton` for already-constructed Firebase instances, `flutter_local_notifications` v22's named-parameter API, `google_sign_in` v7's `authenticate()`/`authorizationClient` split, `csv`-package-style Firestore prefix-search query construction.
- Added unit tests (`IsRecentlyActive`), Bloc tests (`AuthBloc`, `ChatCubit` — via `bloc_test` + `mocktail`, no real Firebase needed), and widget tests (login form validation, message bubble states). 20 tests passing, `flutter analyze` clean except the two errors expected from `firebase_options.dart` not existing until `flutterfire configure` is run.
- **Known limitation**: this app cannot run end-to-end or be verified on a device without a real Firebase project, which requires the account holder's own Google account — documented in README as the one manual setup step.
