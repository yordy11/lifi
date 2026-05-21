import 'package:equatable/equatable.dart';
import '../../models/message_model.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();
  @override
  List<Object?> get props => [];
}

class SendTextMessageEvent extends ChatEvent {
  final String text;
  const SendTextMessageEvent(this.text);
  @override
  List<Object?> get props => [text];
}

class SendImageEvent extends ChatEvent {
  final String imagePath;
  const SendImageEvent(this.imagePath);
  @override
  List<Object?> get props => [imagePath];
}

class SendAudioEvent extends ChatEvent {
  final List<int> audioBytes;
  final Duration duration;
  const SendAudioEvent({required this.audioBytes, required this.duration});
  @override
  List<Object?> get props => [audioBytes, duration];
}

class MessageReceivedEvent extends ChatEvent {
  final ChatMessage message;
  const MessageReceivedEvent(this.message);
  @override
  List<Object?> get props => [message];
}

class MessageStatusUpdatedEvent extends ChatEvent {
  final String messageId;
  final MessageStatus status;
  const MessageStatusUpdatedEvent(this.messageId, this.status);
  @override
  List<Object?> get props => [messageId, status];
}

class ClearChatEvent extends ChatEvent {
  const ClearChatEvent();
}
