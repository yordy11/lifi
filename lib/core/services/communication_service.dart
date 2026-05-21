import 'dart:typed_data';
import 'package:lifi/core/models/device_model.dart';
import 'package:lifi/core/models/lifi_packet.dart';

/// Abstract interface for all serial communication backends.
abstract class CommunicationService {
  /// Stream of fully parsed, CRC-validated packets from the hardware.
  Stream<LifiPacket> get packetStream;

  /// Stream of raw bytes (for debugging / logging).
  Stream<Uint8List> get rawRxStream;

  /// List available devices.
  Future<List<DeviceModel>> discoverDevices();

  /// Open connection to [device] at [baudRate].
  Future<void> connect(DeviceModel device, int baudRate);

  /// Close the active connection.
  Future<void> disconnect();

  /// Write raw bytes to the connected device.
  Future<void> sendRaw(Uint8List bytes);

  bool get isConnected;

  /// Clean up streams and resources.
  void dispose();
}
