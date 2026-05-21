/// CRC-16/CCITT-FALSE implementation for packet integrity checking.
class CrcUtils {
  CrcUtils._();

  static const int _poly = 0x1021;
  static const int _init = 0xFFFF;

  /// Computes CRC-16 over [data] and returns a 2-byte big-endian list.
  static List<int> compute(List<int> data) {
    int crc = _init;
    for (final byte in data) {
      crc ^= (byte & 0xFF) << 8;
      for (int i = 0; i < 8; i++) {
        if ((crc & 0x8000) != 0) {
          crc = ((crc << 1) ^ _poly) & 0xFFFF;
        } else {
          crc = (crc << 1) & 0xFFFF;
        }
      }
    }
    return [(crc >> 8) & 0xFF, crc & 0xFF];
  }

  /// Verifies that the last 2 bytes of [packet] are a valid CRC over the rest.
  static bool verify(List<int> packet) {
    if (packet.length < 2) return false;
    final data = packet.sublist(0, packet.length - 2);
    final expected = compute(data);
    return expected[0] == packet[packet.length - 2] &&
        expected[1] == packet[packet.length - 1];
  }
}
