import 'package:equatable/equatable.dart';
import '../../models/message_model.dart';

class ChatBlocState extends Equatable {
  final List<ChatMessage> messages;
  final bool isSending;
  final String? errorMessage;
  final double? transferProgress; // 0.0 - 1.0 for image/audio transfers

  const ChatBlocState({
    this.messages = const [],
    this.isSending = false,
    this.errorMessage,
    this.transferProgress,
  });

  ChatBlocState copyWith({
    List<ChatMessage>? messages,
    bool? isSending,
    String? errorMessage,
    double? transferProgress,
    bool clearError = false,
    bool clearProgress = false,
  }) {
    return ChatBlocState(
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      transferProgress: clearProgress ? null : (transferProgress ?? this.transferProgress),
    );
  }

  @override
  List<Object?> get props => [messages, isSending, errorMessage, transferProgress];
}
