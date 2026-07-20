# Architecture

## Layering

Clean architecture, feature-first folders — same shape as the other apps in
this portfolio. Each feature under `lib/features/<name>/` has:

```
domain/        entities, repository interfaces, use cases — plain Dart, no Firebase imports
data/          repository implementations, talking to Firebase directly
presentation/  Bloc/Cubit, screens, widgets
```

`lib/core/` holds cross-feature concerns (theme, error types, the `get_it`
DI container, shared state-view widgets).

## Why Bloc/Cubit, and where each is used

The brief asked for this app to demonstrate Bloc handling async Firestore
streams cleanly. Rather than force every screen through the same pattern:

- **`AuthBloc` is a `Bloc`**, not a `Cubit` — auth has genuinely distinct
  triggers (subscribe, sign in with email, sign in with Google, sign up,
  sign out) that read naturally as named events, and a `Bloc`'s
  `on<Event>` handlers keep each one isolated instead of one class with
  five differently-shaped methods.
- **`ChatCubit` and `ConversationsCubit` are `Cubit`s** — each one exists
  to expose a single Firestore stream (plus, for `ChatCubit`, a handful of
  actions: send, retry, paginate, type) as widget-friendly state. There's
  no meaningful "event vocabulary" here beyond "the stream emitted" and "the
  user tapped something," so the extra ceremony of named events would be
  indirection with nothing behind it.
- **Presence is neither** — `PresenceRepository.watchIsOnline()` is a
  single `Stream<bool>` per user, consumed directly by a `StreamBuilder`
  in `PresenceDot`. A Bloc/Cubit wrapping one boolean stream with zero
  actions would be pure ceremony.

**DI**: `get_it`, not Riverpod's own provider graph (that's the
expense-tracker app in this portfolio). Firebase SDK singletons and
repositories are registered once in `core/di/injection.dart`;
Blocs/Cubits are constructed per-screen with their dependencies pulled
from `getIt`, not registered globally, since their lifetime is tied to
one screen's widget tree, not the app's.

## The message list: three sources, one merge

`ChatCubit` is the most involved piece. A chat screen's message list has
to reconcile three things that all want to describe "what messages exist
right now":

1. **The live Firestore window** — the most recent N messages, reactive,
   from `ChatRepository.watchMessages()`.
2. **Older pages** — fetched once via `fetchOlderMessages()` when the user
   scrolls up, static until fetched again.
3. **Locally pending sends** — a message the user just sent, shown
   immediately with `MessageStatus.sending` before Firestore has
   confirmed it.

`_emitMerged()` combines all three into one `Map<id, Message>` (later
entries win) and re-sorts. The reconciliation trick: the client generates
the message's id (a uuid) *before* calling `sendMessage()`, and writes
that same id to Firestore rather than letting `.add()` assign one. When
the live window's next snapshot includes that id, the pending map's entry
for it is simply removed — the "real" one, now with `MessageStatus.sent`,
naturally takes over in the merge. No guessing which pending message a
new snapshot corresponds to.

A failed send stays in the pending map with `MessageStatus.failed`
instead of disappearing, and `retry()` re-runs the same path.

## A lesson carried over from this portfolio's Riverpod app

The expense-tracker app in this portfolio hit a real bug during manual
testing: a Riverpod provider held its own `Ref` across an `await` gap
while nothing was watching it, and got disposed mid-flight, throwing
`Ref used after dispose`. The Bloc/Cubit equivalent of that mistake would
be a `Cubit` that outlives the widget that created it (e.g. a fire-and-
forget async call still running after the screen is popped) calling
`emit()` on a closed instance. `bloc`/`Cubit` throws a `StateError` in that
exact situation (`emit was called after close`).

The defense here is structural rather than a scattered `if (!isClosed)`
check everywhere: every async method in `ChatCubit` that emits checks
`if (isClosed) return;` immediately after its `await`, before touching
`emit()` — visible in `_sendMessage`, `retry`, and `loadOlderMessages`.
`close()` itself cancels every subscription and timer so nothing keeps
running (and potentially trying to `emit()`) after the cubit is gone.

## Presence: Firestore, not Realtime Database — and what that costs

`PresenceRepository` is Firestore-backed for consistency with the rest of
the app's data layer, not Realtime Database. The tradeoff: Realtime
Database has a server-side `onDisconnect()` hook that fires the instant a
client's socket drops, even on a crash or force-quit. Firestore has no
equivalent — presence here is set explicitly on app lifecycle transitions
(`PresenceLifecycleListener`, a `WidgetsBindingObserver`). A killed
process or lost connection leaves the `isOnline` flag stuck on `true`
until `IsRecentlyActive` (a pure, unit-tested function) decides the last
heartbeat is too stale to trust — a few minutes of a user looking
"online" when they aren't, which is an acceptable tradeoff for this app's
scope, not a hidden bug.

## Optimistic-send failure handling vs. offline detection

Two different mechanisms, easy to conflate:

- **`connectivity_plus`** drives the offline banner — a coarse "does this
  device currently have a network path" signal, updated reactively.
- **A failed `sendMessage()` call** drives `MessageStatus.failed` on a
  specific message — this covers the actual write failing, which can
  happen for reasons connectivity_plus wouldn't catch (a permission
  error, Firestore being reachable but the write rejected, etc.), not
  just "no network."

Showing both means a user who's offline sees a banner explaining why
sends will queue, and a user whose specific send failed for some other
reason sees exactly which message needs a retry — collapsing these into
one signal would lose that distinction.

## What's deliberately out of scope

- **Group chat**: `Conversation.participantIds` is a list (not a fixed
  pair) so extending to group chat later doesn't need a schema migration,
  but nothing in this app's logic — read receipts, typing, the
  conversation-tile "other participant" lookup — assumes more than two
  participants. Explicitly called out as a stretch goal in the brief and
  not attempted here.
- **Sending the actual push notification**: needs a Cloud Function (see
  README) — outside what a Flutter client alone can do, since Firestore
  doesn't call FCM on its own.
- **Reliable presence via Realtime Database's `onDisconnect`**: see above.
