import '../core/constants/app_constants.dart';

enum MessageType { text, image, audio }
enum MessageDirection { sent, received }
enum MessageStatus { sending, sent, received, error }

class ChatMessage {
  final String id;
  final MessageType type;
  final MessageDirection direction;
  MessageStatus status;
  final DateTime timestamp;

  // Text
  final String? text;

  // Image
  final String? imagePath;
  final List<int>? imageBytes;

  // Audio
  final String? audioPath;
  final List<int>? audioBytes;
  final Duration? audioDuration;

  ChatMessage({
    required this.id,
    required this.type,
    required this.direction,
    this.status = MessageStatus.sending,
    DateTime? timestamp,
    this.text,
    this.imagePath,
    this.imageBytes,
    this.audioPath,
    this.audioBytes,
    this.audioDuration,
  }) : timestamp = timestamp ?? DateTime.now();

  factory ChatMessage.text({
    required String id,
    required String text,
    required MessageDirection direction,
    MessageStatus status = MessageStatus.sent,
  }) {
    return ChatMessage(
      id: id,
      type: MessageType.text,
      direction: direction,
      status: status,
      text: text,
    );
  }

  factory ChatMessage.image({
    required String id,
    required MessageDirection direction,
    String? imagePath,
    List<int>? imageBytes,
    MessageStatus status = MessageStatus.sent,
  }) {
    return ChatMessage(
      id: id,
      type: MessageType.image,
      direction: direction,
      status: status,
      imagePath: imagePath,
      imageBytes: imageBytes,
    );
  }

  factory ChatMessage.audio({
    required String id,
    required MessageDirection direction,
    String? audioPath,
    List<int>? audioBytes,
    Duration? audioDuration,
    MessageStatus status = MessageStatus.sent,
  }) {
    return ChatMessage(
      id: id,
      type: MessageType.audio,
      direction: direction,
      status: status,
      audioPath: audioPath,
      audioBytes: audioBytes,
      audioDuration: audioDuration,
    );
  }

  int get packetType {
    switch (type) {
      case MessageType.text:
        return AppConstants.typeText;
      case MessageType.image:
        return AppConstants.typeImage;
      case MessageType.audio:
        return AppConstants.typeAudio;
    }
  }

  ChatMessage copyWith({MessageStatus? status, String? audioPath, String? imagePath}) {
    return ChatMessage(
      id: id,
      type: type,
      direction: direction,
      status: status ?? this.status,
      timestamp: timestamp,
      text: text,
      imagePath: imagePath ?? this.imagePath,
      imageBytes: imageBytes,
      audioPath: audioPath ?? this.audioPath,
      audioBytes: audioBytes,
      audioDuration: audioDuration,
    );
  }
}
