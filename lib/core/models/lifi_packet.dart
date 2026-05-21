import 'dart:typed_data';

/// Represents a fully parsed LiFi protocol packet.
class LifiPacket {
  final int type;
  final int packetNum;
  final Uint8List payload;
  final int crc;
  final bool crcValid;

  const LifiPacket({
    required this.type,
    required this.packetNum,
    required this.payload,
    required this.crc,
    required this.crcValid,
  });

  bool get isAck     => type == 0x04;
  bool get isError   => type == 0x05;
  bool get isFragment=> type == 0x06;
  bool get isFragEnd => type == 0x07;

  @override
  String toString() =>
      'LifiPacket(type: 0x${type.toRadixString(16).toUpperCase()}, '
      'pkt#$packetNum, len=${payload.length}, crcOk=$crcValid)';
}
