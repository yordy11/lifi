import 'dart:typed_data';
import 'package:lifi/core/constants/packet_constants.dart';
import 'package:lifi/core/models/lifi_packet.dart';

/// Accumulates incoming fragment packets and reassembles them into
/// a single contiguous byte buffer when all fragments have arrived.
class Fragmenter {
  /// Map of transferId → list of (fragmentIndex, data) pairs.
  final Map<int, _TransferBuffer> _buffers = {};

  /// Called when a complete transfer has been reassembled.
  final void Function(int transferId, int dataType, Uint8List data) onComplete;

  Fragmenter({required this.onComplete});

  /// Feed a fragment (FRAGMENT or FRAG_END) packet.
  void addFragment(LifiPacket pkt) {
    if (!pkt.crcValid) return;
    if (pkt.payload.length < kFragHeaderSize) return;

    final transferId = pkt.payload[0];
    final fragIdx = (pkt.payload[1] << 8) | pkt.payload[2];
    final totalFrags = (pkt.payload[3] << 8) | pkt.payload[4];
    final data = pkt.payload.sublist(kFragHeaderSize);
    final isLast = pkt.isFragEnd;

    _buffers.putIfAbsent(transferId, () => _TransferBuffer(totalFrags));
    final buf = _buffers[transferId]!;
    buf.addFragment(fragIdx, data, isLast: isLast);

    if (buf.isComplete) {
      onComplete(transferId, buf.dataType ?? 0, buf.assemble());
      _buffers.remove(transferId);
    }
  }

  void reset() => _buffers.clear();
}

class _TransferBuffer {
  final int totalFrags;
  int? dataType;
  final Map<int, Uint8List> _fragments = {};
  bool _gotLast = false;

  _TransferBuffer(this.totalFrags);

  void addFragment(int idx, Uint8List data, {required bool isLast}) {
    _fragments[idx] = data;
    if (isLast) _gotLast = true;
  }

  bool get isComplete => _gotLast && _fragments.length >= totalFrags;

  Uint8List assemble() {
    final sorted = _fragments.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final combined = <int>[];
    for (final e in sorted) {
      combined.addAll(e.value);
    }
    return Uint8List.fromList(combined);
  }
}
