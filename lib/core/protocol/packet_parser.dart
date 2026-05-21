import 'dart:typed_data';
import 'package:lifi/core/constants/packet_constants.dart';
import 'package:lifi/core/models/lifi_packet.dart';
import 'package:lifi/core/protocol/crc_calculator.dart';

/// Streaming byte parser that reassembles framed LiFi packets.
///
/// Feed raw bytes from the serial port via [addBytes].
/// Subscribe to [onPacket] to receive fully parsed packets.
class PacketParser {
  final void Function(LifiPacket) onPacket;

  final _buf    = <int>[];
  bool  _inFrame = false;

  PacketParser({required this.onPacket});

  void addBytes(Uint8List bytes) {
    for (final b in bytes) {
      if (!_inFrame) {
        if (b == kStartByte) {
          _buf.clear();
          _inFrame = true;
        }
      } else {
        if (b == kEndByte) {
          _processFrame();
          _inFrame = false;
          _buf.clear();
        } else {
          _buf.add(b);
        }
      }
    }
  }

  /// Frame (without start/end bytes):
  /// [TYPE][PKT_NUM_HI][PKT_NUM_LO][LEN_HI][LEN_LO][...PAYLOAD...][CRC_HI][CRC_LO]
  void _processFrame() {
    // Minimum frame: TYPE(1) + PKT_NUM(2) + LEN(2) + CRC(2) = 7 bytes
    if (_buf.length < 7) return;

    final type      = _buf[0];
    final packetNum = (_buf[1] << 8) | _buf[2];
    final len       = (_buf[3] << 8) | _buf[4];

    // Validate that the declared length matches actual frame
    if (_buf.length != 5 + len + 2) return;

    final payload = Uint8List.fromList(_buf.sublist(5, 5 + len));
    final crcHi   = _buf[5 + len];
    final crcLo   = _buf[5 + len + 1];
    final storedCrc = (crcHi << 8) | crcLo;

    // CRC covers: TYPE + PKT_NUM(2) + LEN(2) + PAYLOAD
    final covered = _buf.sublist(0, 5 + len);
    final computedCrc = CrcCalculator.compute(covered);

    onPacket(LifiPacket(
      type:      type,
      packetNum: packetNum,
      payload:   payload,
      crc:       storedCrc,
      crcValid:  computedCrc == storedCrc,
    ));
  }

  void reset() {
    _buf.clear();
    _inFrame = false;
  }
}
