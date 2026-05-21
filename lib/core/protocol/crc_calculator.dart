/// CRC-16/CCITT-FALSE implementation.
/// Polynomial: 0x1021, Initial value: 0xFFFF.
class CrcCalculator {
  static const int _poly = 0x1021;
  static const int _init = 0xFFFF;

  static final List<int> _table = _buildTable();

  static List<int> _buildTable() {
    final table = List<int>.filled(256, 0);
    for (int i = 0; i < 256; i++) {
      int crc = i << 8;
      for (int j = 0; j < 8; j++) {
        crc = (crc & 0x8000) != 0 ? (crc << 1) ^ _poly : crc << 1;
        crc &= 0xFFFF;
      }
      table[i] = crc;
    }
    return table;
  }

  /// Compute CRC-16 over [data].
  static int compute(List<int> data) {
    int crc = _init;
    for (final byte in data) {
      crc = (_table[((crc >> 8) ^ byte) & 0xFF] ^ (crc << 8)) & 0xFFFF;
    }
    return crc;
  }

  /// Verify that the last two bytes of [data] are the correct CRC.
  static bool verify(List<int> data) {
    if (data.length < 2) return false;
    final payload = data.sublist(0, data.length - 2);
    final stored  = (data[data.length - 2] << 8) | data[data.length - 1];
    return compute(payload) == stored;
  }
}
