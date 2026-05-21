// ─── App Info ────────────────────────────────────────────────
class AppConstants {
  AppConstants._();

  static const String appName = 'LiFi Smart Link';

  // Supported baud rates
  static const List<int> baudRates = [9600, 57600, 115200];
  static const int defaultBaudRate = 115200;

  // Packet framing bytes
  static const int packetStart = 0x7E;
  static const int packetEnd   = 0x7F;

  // Packet type codes
  static const int typeText     = 0x01;
  static const int typeAudio    = 0x02;
  static const int typeImage    = 0x03;
  static const int typeAck      = 0x04;
  static const int typeError    = 0x05;
  static const int typeFragment = 0x06;
  static const int typeFragEnd  = 0x07;

  // Packet / transfer config
  static const int maxPayloadSize    = 512;   // bytes per packet payload
  static const int ackTimeoutMs      = 3000;  // ms to wait for ACK
  static const int maxRetries        = 3;
  static const int maxTransferId     = 255;

  // Chunk sizes for image/audio transfer
  static const int imageChunkSize    = 480;
  static const int audioChunkSize    = 480;

  // Fragment header size: transferId(1) + fragIdx(2) + totalFrags(2) = 5 bytes
  static const int fragHeaderSize    = 5;

  // Image compression quality (1-100)
  static const int imageQuality      = 60;
  static const int maxImageDimension = 800;   // px, resize if larger

  // Audio recording
  static const int audioSampleRate   = 8000;  // Hz
  static const int audioChannels     = 1;     // mono

  // Database table names
  static const String tableMessages  = 'messages';
  static const String tableTransfers = 'transfers';

  // Shared prefs keys
  static const String prefBaudRate   = 'baud_rate';
  static const String prefPacketSize = 'packet_size';
  static const String prefRetryCount = 'retry_count';
  static const String prefTheme      = 'theme_mode'; // 'dark' | 'light'
}

// ─── Legacy top-level aliases (used by core/protocol layer) ──
const int kStartByte    = AppConstants.packetStart;
const int kEndByte      = AppConstants.packetEnd;

const int kTypeText     = AppConstants.typeText;
const int kTypeAudio    = AppConstants.typeAudio;
const int kTypeImage    = AppConstants.typeImage;
const int kTypeAck      = AppConstants.typeAck;
const int kTypeError    = AppConstants.typeError;
const int kTypeFragment = AppConstants.typeFragment;
const int kTypeFragEnd  = AppConstants.typeFragEnd;

const int kFragHeaderSize = AppConstants.fragHeaderSize;

const int kMaxPayloadSize = AppConstants.maxPayloadSize;
const int kAckTimeoutMs   = AppConstants.ackTimeoutMs;
const int kMaxRetries     = AppConstants.maxRetries;
const int kMaxTransferId  = AppConstants.maxTransferId;

const String kTableMessages  = AppConstants.tableMessages;
const String kTableTransfers = AppConstants.tableTransfers;

const String kPrefBaudRate   = AppConstants.prefBaudRate;
const String kPrefPacketSize = AppConstants.prefPacketSize;
const String kPrefRetryCount = AppConstants.prefRetryCount;
const String kPrefTheme      = AppConstants.prefTheme;
