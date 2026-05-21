import '../constants/app_constants.dart';
import 'crc_utils.dart';

/// Builds and parses LiFi packets.
///
/// Packet format:
///   [START(1)] [TYPE(1)] [LENGTH_HI(1)] [LENGTH_LO(1)] [PAYLOAD(N)] [CRC_HI(1)] [CRC_LO(1)] [END(1)]
class PacketBuilder {
  PacketBuilder._();

  /// Builds a complete packet from [type] and [payload].
  static List<int> build(int type, List<int> payload) {
    final length = payload.length;
    final lengthHi = (length >> 8) & 0xFF;
    final lengthLo = length & 0xFF;

    // Data over which CRC is computed: TYPE + LENGTH + PAYLOAD
    final crcData = [type, lengthHi, lengthLo, ...payload];
    final crc = CrcUtils.compute(crcData);

    return [
      AppConstants.packetStart,
      type,
      lengthHi,
      lengthLo,
      ...payload,
      crc[0],
      crc[1],
      AppConstants.packetEnd,
    ];
  }

  /// Attempts to parse a complete packet from [raw] bytes.
  /// Returns null if the packet is invalid or incomplete.
  static ParsedPacket? parse(List<int> raw) {
    if (raw.length < 7) return null; // minimum: START+TYPE+LEN_HI+LEN_LO+CRC_HI+CRC_LO+END

    if (raw.first != AppConstants.packetStart) return null;
    if (raw.last != AppConstants.packetEnd) return null;

    final type = raw[1];
    final length = (raw[2] << 8) | raw[3];

    // Expected total size: 1(START) + 1(TYPE) + 2(LEN) + length(PAYLOAD) + 2(CRC) + 1(END)
    if (raw.length != 7 + length) return null;

    final payload = raw.sublist(4, 4 + length);

    // Verify CRC over TYPE + LENGTH + PAYLOAD
    final crcData = [type, raw[2], raw[3], ...payload];
    final expectedCrc = CrcUtils.compute(crcData);
    final actualCrcHi = raw[4 + length];
    final actualCrcLo = raw[5 + length];

    if (expectedCrc[0] != actualCrcHi || expectedCrc[1] != actualCrcLo) {
      return null; // CRC mismatch
    }

    return ParsedPacket(type: type, payload: payload);
  }
}

class ParsedPacket {
  final int type;
  final List<int> payload;

  const ParsedPacket({required this.type, required this.payload});
}
