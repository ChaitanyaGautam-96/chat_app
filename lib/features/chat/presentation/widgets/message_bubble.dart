import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/message.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    required this.message,
    required this.isMine,
    required this.isReadByOther,
    this.onRetry,
    super.key,
  });

  final Message message;
  final bool isMine;
  final bool isReadByOther;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bubbleColor = isMine
        ? AppTheme.outgoingBubble
        : (isDark ? AppTheme.incomingBubbleDark : AppTheme.incomingBubbleLight);
    final textColor = isMine ? Colors.white : theme.colorScheme.onSurface;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isMine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 12),
            padding: message.isImage
                ? const EdgeInsets.all(4)
                : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: message.isImage
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CachedNetworkImage(
                      imageUrl: message.imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => const SizedBox(
                        width: 160,
                        height: 160,
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                      errorWidget: (_, _, _) => const SizedBox(
                        width: 160,
                        height: 160,
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  )
                : Text(message.text ?? '', style: TextStyle(color: textColor)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.status == MessageStatus.sending) ...[
                  const SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(strokeWidth: 1.5),
                  ),
                  const SizedBox(width: 4),
                  Text('Sending...', style: theme.textTheme.labelSmall),
                ] else if (message.status == MessageStatus.failed) ...[
                  Icon(Icons.error_outline, size: 14, color: theme.colorScheme.error),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: onRetry,
                    child: Text(
                      'Failed — tap to retry',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ] else ...[
                  Text(
                    DateFormat.Hm().format(message.sentAt),
                    style: theme.textTheme.labelSmall,
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      isReadByOther ? Icons.done_all : Icons.done,
                      size: 14,
                      color: isReadByOther
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
