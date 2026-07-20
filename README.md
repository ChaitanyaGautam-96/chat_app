# Chat App

A real-time 1:1 messaging app: email/Google sign-in, live Firestore-backed
conversations, typing indicators, read receipts, image sharing, offline
handling, and push notifications.

Built as the Bloc/Cubit-focused entry in a small portfolio of Flutter apps,
each demonstrating a different state-management approach. See
[ARCHITECTURE.md](ARCHITECTURE.md) for the reasoning behind the specific
choices, including a real lifecycle bug the expense-tracker app in this
portfolio hit and how that shaped this app's Bloc/Cubit disposal patterns.

## Features

- Email/password and Google sign-in (Firebase Auth)
- 1:1 conversations with a live message stream (Firestore)
- Optimistic sending — a message appears immediately with a "sending"
  state, reconciled against the same id once Firestore confirms it, with a
  retry affordance if the write fails
- Message pagination — the live window holds the most recent messages;
  older history pages in on demand rather than growing the listener forever
- Typing indicator and read receipts
- Image sharing (Firebase Storage)
- Online/offline presence indicator
- Offline banner + automatic retry once connectivity returns
- Push notifications for new messages (Firebase Cloud Messaging)

## Tech stack

| Layer | Choice | Why |
|---|---|---|
| State management | `flutter_bloc` | Required by the brief; `AuthBloc` (discrete events) for auth, `Cubit`s (`ChatCubit`, `ConversationsCubit`) for simpler stream-driven state — see ARCHITECTURE.md |
| DI | `get_it` | This app demonstrates get_it (the expense-tracker app in this portfolio demonstrates Riverpod's own DI instead) |
| Backend | Firebase (Auth, Firestore, Storage, Cloud Messaging) | Real-time listeners map directly onto Bloc/Cubit streams |
| Error handling | `fpdart` (`Either`) + a typed `Failure` hierarchy | Repositories return typed failures instead of throwing |
| Images | `image_picker` + `cached_network_image` | Pick from gallery, cache network loads in the message list |
| Connectivity | `connectivity_plus` | Drives the offline banner |

## Firebase setup (required — this is the one manual step)

This app needs your own Firebase project — I can't provision one on your
behalf, since that requires your Google account. One-time setup:

1. Create a project at [console.firebase.google.com](https://console.firebase.google.com).
2. Enable **Authentication** → Email/Password and Google sign-in providers.
3. Enable **Firestore Database** and **Storage** (start in test mode for
   local development, then lock down rules before shipping).
4. Enable **Cloud Messaging**.
5. Install the FlutterFire CLI and run it from this directory:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This generates `lib/firebase_options.dart` and the platform config files
   (`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`)
   — all deliberately gitignored, since they're tied to your specific
   Firebase project, not something to commit and share.
6. Firestore composite indexes: the conversations query
   (`participantIds` array-contains + `orderBy(lastMessageAt)`) needs a
   composite index. Firestore will print a direct link to create it the
   first time the query runs and the index is missing — click it once.
7. **Not included**: actually triggering a push notification when a
   message is written needs a Cloud Function (Firestore doesn't call FCM on
   its own). This client registers the FCM token and displays foreground
   notifications; a function like this (deployed separately, not part of
   this Flutter project) is what would send the push:
   ```js
   exports.onNewMessage = onDocumentCreated(
     "conversations/{conversationId}/messages/{messageId}",
     async (event) => {
       // look up the other participant's fcmToken, send via admin.messaging()
     }
   );
   ```

Until `flutterfire configure` has been run, `flutter analyze`/`flutter run`
will fail on the missing `firebase_options.dart` import in `lib/main.dart`
— that's expected, not a bug. Everything else (`flutter test`,
`flutter analyze` on any file except `main.dart`) works without it, since
no other file in this app touches Firebase's generated config directly.

## Running locally

```bash
flutter pub get
# ... complete the Firebase setup above first ...
flutter run
```

## Testing

```bash
flutter test
```

Covers pure domain logic (`IsRecentlyActive`), `AuthBloc` and `ChatCubit`
state transitions against a mocked `AuthRepository`/`ChatRepository`
(`mocktail` + `bloc_test` — no real Firebase involved), and widget tests
for the login form and message bubble states.

**Worth an `integration_test` if this app keeps growing**: sign in, send a
message, and confirm it round-trips through a real (or emulated) Firestore
instance and shows up as read once the recipient opens the thread. That's
exactly the kind of cross-service interaction unit/widget tests can't
cover — the Firebase Local Emulator Suite would be the way to run it in CI
without touching a real project.

## Folder structure

```
lib/
  core/                  Theme, error types, DI container (get_it), shared widgets
  features/
    auth/                Email/Google sign-in, AuthBloc
    chat/                Messaging, pagination, typing, images — ChatCubit/ConversationsCubit
    presence/             Online/offline indicator
    notifications/        FCM wiring
  app.dart               Auth-gated navigation (LoginScreen vs. conversations list)
  main.dart              Entry point — Firebase.initializeApp + get_it setup
test/
  features/...            Mirrors lib/features/
```

Each feature folder is `domain/` (entities, repository interfaces, use
cases) → `data/` (Firebase-backed repository implementations) → `presentation/`
(Bloc/Cubit, screens, widgets) — clean architecture, feature-first.

## Screenshots

_placeholder — add screenshots of the conversation list, chat screen (with
typing indicator and read receipts), and login screen here before
publishing._
