import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../presence/domain/presence_repository.dart';

/// A small colored dot overlaid on an avatar, reflecting [userId]'s
/// online status via a direct `StreamBuilder` — presence is a single
/// boolean stream per user, not complex enough to warrant its own
/// Bloc/Cubit.
class PresenceDot extends StatelessWidget {
  const PresenceDot({
    required this.userId,
    required this.presenceRepository,
    super.key,
  });

  final String userId;
  final PresenceRepository presenceRepository;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: presenceRepository.watchIsOnline(userId),
      builder: (context, snapshot) {
        final isOnline = snapshot.data ?? false;
        if (!isOnline) return const SizedBox.shrink();
        return Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: AppTheme.onlineDot,
            shape: BoxShape.circle,
            border: Border.all(color: Theme.of(context).colorScheme.surface, width: 2),
          ),
        );
      },
    );
  }
}
