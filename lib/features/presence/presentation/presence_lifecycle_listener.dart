import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/presence_repository.dart';

/// Marks [userId] online while the app is in the foreground and offline
/// the moment it's backgrounded or closed.
///
/// This is the acknowledged limitation documented on [PresenceRepository]:
/// there's no server-side `onDisconnect` hook (that needs Realtime
/// Database, not Firestore), so a force-quit or lost connection means the
/// "online" flag only gets corrected once `IsRecentlyActive`'s staleness
/// window elapses, not instantly.
class PresenceLifecycleListener extends StatefulWidget {
  const PresenceLifecycleListener({
    required this.userId,
    required this.presenceRepository,
    required this.child,
    super.key,
  });

  final String? userId;
  final PresenceRepository presenceRepository;
  final Widget child;

  @override
  State<PresenceLifecycleListener> createState() =>
      _PresenceLifecycleListenerState();
}

class _PresenceLifecycleListenerState extends State<PresenceLifecycleListener>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setOnlineIfSignedIn();
  }

  @override
  void didUpdateWidget(PresenceLifecycleListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _setOnlineIfSignedIn();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setOfflineIfSignedIn();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _setOnlineIfSignedIn();
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        _setOfflineIfSignedIn();
    }
  }

  void _setOnlineIfSignedIn() {
    final userId = widget.userId;
    if (userId != null) unawaited(widget.presenceRepository.setOnline(userId));
  }

  void _setOfflineIfSignedIn() {
    final userId = widget.userId;
    if (userId != null) unawaited(widget.presenceRepository.setOffline(userId));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
