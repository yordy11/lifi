import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/packet_builder.dart';
import '../../models/message_model.dart';
import '../../services/serial_service.dart';
import 'chat_event.dart';
import 'chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatBlocState> {
  final SerialService _serialService;
  StreamSubscription<ParsedPacket>? _packetSub;

  // Buffer for reassembling chunked image/audio payloads
  final List<int> _incomingBuffer = [];
  int? _expectedType;
  int _expectedLength = 0;

  ChatBloc({required SerialService serialService})
      : _serialService = serialService,
        super(const ChatBlocState()) {
    on<SendTextMessageEvent>(_onSendText);
    on<SendImageEvent>(_onSendImage);
    on<SendAudioEvent>(_onSendAudio);
    on<MessageReceivedEvent>(_onMessageReceived);
    on<MessageStatusUpdatedEvent>(_onStatusUpdated);
    on<ClearChatEvent>(_onClear);

    _packetSub = _serialService.packetStream.listen(_handleIncomingPacket);
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  void _handleIncomingPacket(ParsedPacket packet) {
    switch (packet.type) {
      case AppConstants.typeText:
        final text = utf8.decode(packet.payload, allowMalformed: true);
        add(MessageReceivedEvent(ChatMessage.text(
          id: _newId(),
          text: text,
          direction: MessageDirection.received,
          status: MessageStatus.received,
        )));
        break;

      case AppConstants.typeImage:
        _handleChunkedData(packet, MessageType.image);
        break;

      case AppConstants.typeAudio:
        _handleChunkedData(packet, MessageType.audio);
        break;

      case AppConstants.typeAck:
        // ACK handling could update message status
        break;
    }
  }

  void _handleChunkedData(ParsedPacket packet, MessageType type) {
    // Simple protocol: first packet has 4-byte total length header
    if (_expectedType == null) {
      if (packet.payload.length < 4) return;
      _expectedLength = (packet.payload[0] << 24) |
          (packet.payload[1] << 16) |
          (packet.payload[2] << 8) |
          packet.payload[3];
      _expectedType = packet.type;
      _incomingBuffer.clear();
      _incomingBuffer.addAll(packet.payload.sublist(4));
    } else {
      _incomingBuffer.addAll(packet.payload);
    }

    if (_incomingBuffer.length >= _expectedLength) {
      final data = _incomingBuffer.sublist(0, _expectedLength);
      _incomingBuffer.clear();
      _expectedType = null;
      _expectedLength = 0;

      if (type == MessageType.image) {
        add(MessageReceivedEvent(ChatMessage.image(
          id: _newId(),
          direction: MessageDirection.received,
          imageBytes: data,
          status: MessageStatus.received,
        )));
      } else {
        add(MessageReceivedEvent(ChatMessage.audio(
          id: _newId(),
          direction: MessageDirection.received,
          audioBytes: data,
          status: MessageStatus.received,
        )));
      }
    }
  }

  Future<void> _onSendText(
      SendTextMessageEvent event, Emitter<ChatBlocState> emit) async {
    final id = _newId();
    final msg = ChatMessage.text(
      id: id,
      text: event.text,
      direction: MessageDirection.sent,
      status: MessageStatus.sending,
    );
    emit(state.copyWith(messages: [...state.messages, msg]));

    final payload = utf8.encode(event.text);
    final success =
        await _serialService.sendPacket(AppConstants.typeText, payload);

    final updated = msg.copyWith(
        status: success ? MessageStatus.sent : MessageStatus.error);
    final msgs = state.messages.map((m) => m.id == id ? updated : m).toList();
    emit(state.copyWith(messages: msgs));
  }

  Future<void> _onSendImage(
      SendImageEvent event, Emitter<ChatBlocState> emit) async {
    final id = _newId();
    final msg = ChatMessage.image(
      id: id,
      direction: MessageDirection.sent,
      imagePath: event.imagePath,
      status: MessageStatus.sending,
    );
    emit(state.copyWith(messages: [...state.messages, msg], isSending: true));

    try {
      final bytes = await File(event.imagePath).readAsBytes();
      final success = await _sendChunked(
        AppConstants.typeImage,
        bytes.toList(),
        (p) => emit(state.copyWith(transferProgress: p)),
      );

      final updated =
          msg.copyWith(status: success ? MessageStatus.sent : MessageStatus.error);
      final msgs =
          state.messages.map((m) => m.id == id ? updated : m).toList();
      emit(state.copyWith(
          messages: msgs, isSending: false, clearProgress: true));
    } catch (_) {
      final updated = msg.copyWith(status: MessageStatus.error);
      final msgs =
          state.messages.map((m) => m.id == id ? updated : m).toList();
      emit(state.copyWith(
          messages: msgs, isSending: false, clearProgress: true));
    }
  }

  Future<void> _onSendAudio(
      SendAudioEvent event, Emitter<ChatBlocState> emit) async {
    final id = _newId();
    final msg = ChatMessage.audio(
      id: id,
      direction: MessageDirection.sent,
      audioBytes: event.audioBytes,
      audioDuration: event.duration,
      status: MessageStatus.sending,
    );
    emit(state.copyWith(messages: [...state.messages, msg], isSending: true));

    final success = await _sendChunked(
      AppConstants.typeAudio,
      event.audioBytes,
      (p) => emit(state.copyWith(transferProgress: p)),
    );

    final updated =
        msg.copyWith(status: success ? MessageStatus.sent : MessageStatus.error);
    final msgs = state.messages.map((m) => m.id == id ? updated : m).toList();
    emit(state.copyWith(
        messages: msgs, isSending: false, clearProgress: true));
  }

  /// Sends large data in chunks with a 4-byte length header in the first packet.
  Future<bool> _sendChunked(
    int type,
    List<int> data,
    void Function(double) onProgress,
  ) async {
    final totalLength = data.length;
    final lengthHeader = [
      (totalLength >> 24) & 0xFF,
      (totalLength >> 16) & 0xFF,
      (totalLength >> 8) & 0xFF,
      totalLength & 0xFF,
    ];

    // First chunk includes the length header
    final chunkSize = type == AppConstants.typeImage
        ? AppConstants.imageChunkSize
        : AppConstants.audioChunkSize;

    int offset = 0;
    bool firstChunk = true;
    int sent = 0;

    while (offset < totalLength) {
      final end = (offset + chunkSize).clamp(0, totalLength);
      final chunk = data.sublist(offset, end);

      final payload = firstChunk ? [...lengthHeader, ...chunk] : chunk;
      firstChunk = false;

      final ok = await _serialService.sendPacket(type, payload);
      if (!ok) return false;

      sent += chunk.length;
      onProgress(sent / totalLength);
      offset = end;

      // Small delay between chunks to avoid overwhelming the receiver
      await Future.delayed(const Duration(milliseconds: 10));
    }
    return true;
  }

  void _onMessageReceived(
      MessageReceivedEvent event, Emitter<ChatBlocState> emit) {
    emit(state.copyWith(messages: [...state.messages, event.message]));
  }

  void _onStatusUpdated(
      MessageStatusUpdatedEvent event, Emitter<ChatBlocState> emit) {
    final msgs = state.messages
        .map((m) => m.id == event.messageId ? m.copyWith(status: event.status) : m)
        .toList();
    emit(state.copyWith(messages: msgs));
  }

  void _onClear(ClearChatEvent event, Emitter<ChatBlocState> emit) {
    emit(state.copyWith(messages: []));
  }

  @override
  Future<void> close() async {
    await _packetSub?.cancel();
    return super.close();
  }
}
