import 'package:equatable/equatable.dart';

enum MessageDirection { tx, rx }
enum MessageStatus    { sending, sent, delivered, failed, received }

class MessageModel extends Equatable {
  final int?   id;
  final String content;
  final MessageDirection direction;
  final MessageStatus    status;
  final DateTime timestamp;
  final int?   packetNum;

  const MessageModel({
    this.id,
    required this.content,
    required this.direction,
    required this.status,
    required this.timestamp,
    this.packetNum,
  });

  MessageModel copyWith({
    int? id,
    String? content,
    MessageDirection? direction,
    MessageStatus? status,
    DateTime? timestamp,
    int? packetNum,
  }) => MessageModel(
    id:        id        ?? this.id,
    content:   content   ?? this.content,
    direction: direction ?? this.direction,
    status:    status    ?? this.status,
    timestamp: timestamp ?? this.timestamp,
    packetNum: packetNum ?? this.packetNum,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'content':   content,
    'direction': direction.name,
    'status':    status.name,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'packet_num':packetNum,
  };

  factory MessageModel.fromMap(Map<String, dynamic> m) => MessageModel(
    id:        m['id'] as int?,
    content:   m['content'] as String,
    direction: MessageDirection.values.byName(m['direction']),
    status:    MessageStatus.values.byName(m['status']),
    timestamp: DateTime.fromMillisecondsSinceEpoch(m['timestamp'] as int),
    packetNum: m['packet_num'] as int?,
  );

  bool get isSent     => direction == MessageDirection.tx;
  bool get isReceived => direction == MessageDirection.rx;

  @override
  List<Object?> get props => [id, content, direction, status, timestamp];
}
