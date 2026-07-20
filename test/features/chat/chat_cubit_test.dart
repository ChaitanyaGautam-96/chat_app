import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/core/error/failures.dart';
import 'package:chat_app/features/chat/domain/entities/message.dart';
import 'package:chat_app/features/chat/domain/repositories/chat_repository.dart';
import 'package:chat_app/features/chat/presentation/bloc/chat_cubit.dart';
import 'package:chat_app/features/chat/presentation/bloc/chat_state.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockChatRepository extends Mock implements ChatRepository {}

class MockConnectivity extends Mock implements Connectivity {}

void main() {
  late MockChatRepository chatRepository;
  late MockConnectivity connectivity;
  late StreamController<List<Message>> messagesController;

  const conversationId = 'c1';
  const currentUserId = 'me';

  setUpAll(() {
    registerFallbackValue(
      Message(
        id: 'fallback',
        conversationId: conversationId,
        senderId: currentUserId,
        sentAt: DateTime(2026),
        status: MessageStatus.sent,
        text: 'fallback',
      ),
    );
  });

  setUp(() {
    chatRepository = MockChatRepository();
    connectivity = MockConnectivity();
    messagesController = StreamController<List<Message>>.broadcast();

    when(
      () => chatRepository.watchMessages(conversationId),
    ).thenAnswer((_) => messagesController.stream);
    when(
      () => chatRepository.markConversationRead(
        conversationId: any(named: 'conversationId'),
        userId: any(named: 'userId'),
      ),
    ).thenAnswer((_) async => right(unit));
    when(
      () => connectivity.onConnectivityChanged,
    ).thenAnswer((_) => const Stream.empty());
  });

  tearDown(() => messagesController.close());

  ChatCubit buildCubit() => ChatCubit(
    conversationId: conversationId,
    currentUserId: currentUserId,
    chatRepository: chatRepository,
    connectivity: connectivity,
  );

  Message textMessage(String id, {MessageStatus status = MessageStatus.sent}) {
    return Message(
      id: id,
      conversationId: conversationId,
      senderId: currentUserId,
      sentAt: DateTime(2026),
      status: status,
      text: 'hi $id',
    );
  }

  blocTest<ChatCubit, ChatState>(
    'reflects the live Firestore window once it emits',
    build: buildCubit,
    act: (cubit) => messagesController.add([textMessage('m1')]),
    expect: () => [
      isA<ChatState>()
          .having((s) => s.isLoading, 'isLoading', false)
          .having((s) => s.messages.map((m) => m.id), 'ids', ['m1']),
    ],
  );

  blocTest<ChatCubit, ChatState>(
    'shows a message optimistically while it is still sending',
    setUp: () {
      when(
        () => chatRepository.sendMessage(
          messageId: any(named: 'messageId'),
          conversationId: any(named: 'conversationId'),
          senderId: any(named: 'senderId'),
          text: any(named: 'text'),
          imageUrl: any(named: 'imageUrl'),
        ),
        // Never resolves within the test — asserts the optimistic entry
        // shows up before the repository call completes.
      ).thenAnswer((_) => Completer<Either<Failure, Unit>>().future);
    },
    build: buildCubit,
    act: (cubit) async {
      unawaited(cubit.sendText('hello'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
    },
    expect: () => [
      isA<ChatState>()
          .having((s) => s.messages, 'messages', hasLength(1))
          .having(
            (s) => s.messages.single.status,
            'status',
            MessageStatus.sending,
          ),
    ],
  );

  blocTest<ChatCubit, ChatState>(
    'marks a message failed when the repository send fails',
    setUp: () {
      when(
        () => chatRepository.sendMessage(
          messageId: any(named: 'messageId'),
          conversationId: any(named: 'conversationId'),
          senderId: any(named: 'senderId'),
          text: any(named: 'text'),
          imageUrl: any(named: 'imageUrl'),
        ),
      ).thenAnswer((_) async => left(const NetworkFailure()));
    },
    build: buildCubit,
    act: (cubit) => cubit.sendText('hello'),
    expect: () => [
      isA<ChatState>().having(
        (s) => s.messages.single.status,
        'status while sending',
        MessageStatus.sending,
      ),
      isA<ChatState>().having(
        (s) => s.messages.single.status,
        'status after failure',
        MessageStatus.failed,
      ),
    ],
  );

  blocTest<ChatCubit, ChatState>(
    'retrying a failed message shows it as sending again',
    setUp: () {
      when(
        () => chatRepository.sendMessage(
          messageId: any(named: 'messageId'),
          conversationId: any(named: 'conversationId'),
          senderId: any(named: 'senderId'),
          text: any(named: 'text'),
          imageUrl: any(named: 'imageUrl'),
        ),
      ).thenAnswer((_) async => left(const NetworkFailure()));
      when(
        () => chatRepository.retryMessage(any()),
      ).thenAnswer((_) async => right(unit));
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.sendText('hello');
      final failed = cubit.state.messages.single;
      await cubit.retry(failed);
    },
    verify: (cubit) {
      expect(cubit.state.messages.single.status, MessageStatus.sending);
      verify(() => chatRepository.retryMessage(any())).called(1);
    },
  );
}
