import 'package:chat_app/features/chat/domain/entities/message.dart';
import 'package:chat_app/features/chat/presentation/widgets/message_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Message message({
    required MessageStatus status,
    List<String> readBy = const [],
  }) {
    return Message(
      id: 'm1',
      conversationId: 'c1',
      senderId: 'me',
      sentAt: DateTime(2026, 1, 1, 9, 30),
      status: status,
      text: 'Hello there',
      readBy: readBy,
    );
  }

  Future<void> pumpBubble(
    WidgetTester tester, {
    required Message message,
    bool isMine = true,
    bool isReadByOther = false,
    VoidCallback? onRetry,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            message: message,
            isMine: isMine,
            isReadByOther: isReadByOther,
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }

  testWidgets('shows a sending indicator while the message is in flight', (
    tester,
  ) async {
    await pumpBubble(tester, message: message(status: MessageStatus.sending));
    expect(find.text('Sending...'), findsOneWidget);
  });

  testWidgets('shows a retry affordance and invokes onRetry when tapped', (
    tester,
  ) async {
    var retried = false;
    await pumpBubble(
      tester,
      message: message(status: MessageStatus.failed),
      onRetry: () => retried = true,
    );

    expect(find.text('Failed — tap to retry'), findsOneWidget);
    await tester.tap(find.text('Failed — tap to retry'));
    expect(retried, isTrue);
  });

  testWidgets('shows a double check when read by the other participant', (
    tester,
  ) async {
    await pumpBubble(
      tester,
      message: message(status: MessageStatus.sent),
      isReadByOther: true,
    );
    expect(find.byIcon(Icons.done_all), findsOneWidget);
  });

  testWidgets('shows a single check when sent but not yet read', (
    tester,
  ) async {
    await pumpBubble(
      tester,
      message: message(status: MessageStatus.sent),
    );
    expect(find.byIcon(Icons.done), findsOneWidget);
    expect(find.byIcon(Icons.done_all), findsNothing);
  });
}
