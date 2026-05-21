import 'dart:async';
import 'dart:typed_data';
import 'package:lifi/core/constants/app_constants.dart';
import 'package:lifi/core/constants/packet_constants.dart';
import 'package:lifi/core/models/lifi_packet.dart';
import 'package:lifi/core/protocol/packet_builder.dart';
import 'package:lifi/core/services/communication_service.dart';

/// High-level send queue on top of CommunicationService.
/// Handles ACK waiting, retry logic, and packet numbering.
class TransferQueue {
  final CommunicationService _service;
  final PacketBuilder _builder = PacketBuilder();

  int _retryCount = kMaxRetries;
  int _maxPayload = kMaxPayloadSize;

  // Map of packetNum → completer waiting for ACK
  final Map<int, Completer<bool>> _pending = {};

  StreamSubscription<LifiPacket>? _ackSub;

  TransferQueue(this._service) {
    _ackSub = _service.packetStream.listen(_onPacket);
  }

  void configure({int? retryCount, int? maxPayload}) {
    if (retryCount != null) _retryCount = retryCount;
    if (maxPayload != null) _maxPayload = maxPayload;
  }

  void _onPacket(LifiPacket pkt) {
    if (pkt.type == kTypeAck && _pending.containsKey(pkt.packetNum)) {
      _pending[pkt.packetNum]!.complete(true);
      _pending.remove(pkt.packetNum);
    } else if (pkt.type == kTypeError && _pending.containsKey(pkt.packetNum)) {
      _pending[pkt.packetNum]!.complete(false);
      _pending.remove(pkt.packetNum);
    }
  }

  /// Send a text message. Returns true if delivered.
  Future<bool> sendText(String text) async {
    final pkt = _builder.buildText(text);
    return _sendWithRetry(pkt, _extractPacketNum(pkt));
  }

  /// Send a binary blob (image/audio) as fragments.
  /// [onProgress] is called with bytes sent so far.
  Future<bool> sendBinary(
    int type,
    Uint8List data, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final fragments = _builder.buildFragments(type, data, _maxPayload);
    int sent = 0;
    for (final frag in fragments) {
      final pktNum = _extractPacketNum(frag);
      final ok = await _sendWithRetry(frag, pktNum);
      if (!ok) return false;
      sent += frag.length;
      onProgress?.call(sent, data.length);
    }
    return true;
  }

  Future<bool> _sendWithRetry(Uint8List frame, int packetNum) async {
    for (int attempt = 0; attempt <= _retryCount; attempt++) {
      final completer = Completer<bool>();
      _pending[packetNum] = completer;

      await _service.sendRaw(frame);

      final acked = await completer.future.timeout(
        const Duration(milliseconds: kAckTimeoutMs),
        onTimeout: () {
          _pending.remove(packetNum);
          return false;
        },
      );

      if (acked) return true;
    }
    return false;
  }

  /// Extract the packet number from a built frame (bytes 2-3 after START_BYTE).
  int _extractPacketNum(Uint8List frame) {
    if (frame.length < 4) return 0;
    return (frame[2] << 8) | frame[3];
  }

  void dispose() {
    _ackSub?.cancel();
    for (final c in _pending.values) {
      if (!c.isCompleted) c.complete(false);
    }
    _pending.clear();
  }
}
