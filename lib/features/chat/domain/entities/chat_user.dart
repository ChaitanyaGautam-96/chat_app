import 'package:equatable/equatable.dart';

/// A minimal user projection for "start a new conversation" search
/// results — deliberately not the auth feature's `AppUser`, so the chat
/// feature doesn't depend on auth's domain layer for something this small.
class ChatUser extends Equatable {
  const ChatUser({required this.uid, required this.displayName, this.photoUrl});

  final String uid;
  final String displayName;
  final String? photoUrl;

  @override
  List<Object?> get props => [uid, displayName, photoUrl];
}
