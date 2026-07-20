import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/state_views.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/chat/presentation/screens/conversations_list_screen.dart';
import 'features/notifications/data/fcm_service.dart';
import 'features/presence/domain/presence_repository.dart';
import 'features/presence/presentation/presence_lifecycle_listener.dart';

class ChatApp extends StatelessWidget {
  const ChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: BlocProvider(
        create: (_) => AuthBloc(authRepository: getIt<AuthRepository>())
          ..add(const AuthSubscriptionRequested()),
        child: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        switch (state.status) {
          case AuthStatus.unknown:
            return const Scaffold(body: LoadingView());
          case AuthStatus.unauthenticated:
            return const LoginScreen();
          case AuthStatus.authenticated:
            return _AuthenticatedShell(userId: state.user!.uid);
        }
      },
    );
  }
}

/// Everything that should only happen once someone is actually signed
/// in: registering the FCM token and starting the presence heartbeat.
/// A `StatefulWidget` (not a `BlocListener`) because both are one-time
/// setup keyed on this widget's lifetime, not a reaction to a state
/// transition stream.
class _AuthenticatedShell extends StatefulWidget {
  const _AuthenticatedShell({required this.userId});

  final String userId;

  @override
  State<_AuthenticatedShell> createState() => _AuthenticatedShellState();
}

class _AuthenticatedShellState extends State<_AuthenticatedShell> {
  @override
  void initState() {
    super.initState();
    unawaited(getIt<FcmService>().initialize(userId: widget.userId));
  }

  @override
  Widget build(BuildContext context) {
    return PresenceLifecycleListener(
      userId: widget.userId,
      presenceRepository: getIt<PresenceRepository>(),
      child: ConversationsListScreen(currentUserId: widget.userId),
    );
  }
}
