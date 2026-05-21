import 'dart:typed_data';
import 'package:lifi/core/constants/packet_constants.dart';
import 'package:lifi/core/protocol/crc_calculator.dart';

/// Builds binary LiFi packets from raw payload data.
///
/// Packet layout:
/// [START_BYTE][TYPE][PKT_NUM_HI][PKT_NUM_LO][LEN_HI][LEN_LO][...PAYLOAD...][CRC_HI][CRC_LO][END_BYTE]
class PacketBuilder {
  int _packetCounter = 0;

  int get _nextPacketNum {
    _packetCounter = (_packetCounter + 1) % 65536;
    return _packetCounter;
  }

  /// Build a single packet.
  Uint8List build(int type, Uint8List payload, {int? packetNum}) {
    final pktNum = packetNum ?? _nextPacketNum;
    final len    = payload.length;

    // Assemble the CRC-covered region: TYPE + PKT_NUM(2) + LEN(2) + PAYLOAD
    final covered = <int>[
      type,
      (pktNum >> 8) & 0xFF, pktNum & 0xFF,
      (len   >> 8) & 0xFF, len   & 0xFF,
      ...payload,
    ];

    final crc = CrcCalculator.compute(covered);

    return Uint8List.fromList([
      kStartByte,
      ...covered,
      (crc >> 8) & 0xFF, crc & 0xFF,
      kEndByte,
    ]);
  }

  /// Build an ACK packet for the given [packetNum].
  Uint8List buildAck(int packetNum) =>
      build(kTypeAck, Uint8List(0), packetNum: packetNum);

  /// Build an ERROR packet.
  Uint8List buildError(int packetNum) =>
      build(kTypeError, Uint8List(0), packetNum: packetNum);

  /// Build a text payload packet.
  Uint8List buildText(String text) {
    final bytes = Uint8List.fromList(text.codeUnits);
    return build(kTypeText, bytes);
  }

  /// Build fragment packets from a large [data] blob.
  /// Returns a list of raw packet bytes to send sequentially.
  List<Uint8List> buildFragments(int type, Uint8List data, int maxPayload) {
    // Usable payload per fragment: maxPayload - kFragHeaderSize (5 bytes)
    final chunkSize    = maxPayload - kFragHeaderSize;
    final totalFrags   = ((data.length + chunkSize - 1) ~/ chunkSize)
        .clamp(1, 65535);
    final transferId   = DateTime.now().millisecondsSinceEpoch & 0xFF;
    final packets      = <Uint8List>[];

    for (int i = 0; i < totalFrags; i++) {
      final start    = i * chunkSize;
      final end      = (start + chunkSize).clamp(0, data.length);
      final chunk    = data.sublist(start, end);
      final isLast   = i == totalFrags - 1;
      final fragType = isLast ? kTypeFragEnd : kTypeFragment;

      // Fragment header: [transferId(1)][fragIdx HI][fragIdx LO][total HI][total LO]
      final header = <int>[
        transferId,
        (i >> 8) & 0xFF, i & 0xFF,
        (totalFrags >> 8) & 0xFF, totalFrags & 0xFF,
      ];

      final payload = Uint8List.fromList([...header, ...chunk]);
      packets.add(build(fragType, payload));
    }
    return packets;
  }
}
