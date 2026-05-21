import 'dart:async';
import 'dart:typed_data';
import 'package:usb_serial/usb_serial.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/packet_builder.dart';

enum ConnectionState { disconnected, connecting, connected, error }

class SerialDevice {
  final UsbDevice device;
  final String name;
  final int vendorId;
  final int productId;

  const SerialDevice({
    required this.device,
    required this.name,
    required this.vendorId,
    required this.productId,
  });

  @override
  String toString() => '$name (VID:${vendorId.toRadixString(16).toUpperCase()} '
      'PID:${productId.toRadixString(16).toUpperCase()})';
}

class SerialService {
  UsbPort? _port;
  StreamSubscription<Uint8List>? _inputSub;
  StreamSubscription<UsbEvent>? _eventSub;

  final _connectionStateController =
      StreamController<ConnectionState>.broadcast();
  final _packetController = StreamController<ParsedPacket>.broadcast();
  final _rawBytesController = StreamController<List<int>>.broadcast();
  final _devicesController = StreamController<List<SerialDevice>>.broadcast();

  Stream<ConnectionState> get connectionStateStream =>
      _connectionStateController.stream;
  Stream<ParsedPacket> get packetStream => _packetController.stream;
  Stream<List<int>> get rawBytesStream => _rawBytesController.stream;
  Stream<List<SerialDevice>> get devicesStream => _devicesController.stream;

  ConnectionState _state = ConnectionState.disconnected;
  ConnectionState get state => _state;

  int _baudRate = AppConstants.defaultBaudRate;
  int get baudRate => _baudRate;

  // Buffer for incoming bytes (packet reassembly)
  final List<int> _buffer = [];

  void _setState(ConnectionState s) {
    _state = s;
    _connectionStateController.add(s);
  }

  /// Lists all currently attached USB serial devices.
  Future<List<SerialDevice>> listDevices() async {
    final devices = await UsbSerial.listDevices();
    final result = devices
        .map((d) => SerialDevice(
              device: d,
              name: d.productName ?? 'Unknown Device',
              vendorId: d.vid ?? 0,
              productId: d.pid ?? 0,
            ))
        .toList();
    _devicesController.add(result);
    return result;
  }

  /// Connects to [device] at [baudRate].
  Future<bool> connect(SerialDevice device, {int? baudRate}) async {
    if (_state == ConnectionState.connected) await disconnect();
    _setState(ConnectionState.connecting);
    _baudRate = baudRate ?? AppConstants.defaultBaudRate;

    try {
      _port = await device.device.create();

      if (_port == null) {
        _setState(ConnectionState.error);
        return false;
      }

      final opened = await _port!.open();
      if (!opened) {
        _setState(ConnectionState.error);
        return false;
      }

      await _port!.setDTR(true);
      await _port!.setRTS(true);
      await _port!.setPortParameters(
        _baudRate,
        UsbPort.DATABITS_8,
        UsbPort.STOPBITS_1,
        UsbPort.PARITY_NONE,
      );

      _inputSub = _port!.inputStream?.listen(
        _onData,
        onError: (_) => _setState(ConnectionState.error),
        onDone: () => _setState(ConnectionState.disconnected),
      );

      // Listen for USB detach events
      _eventSub = UsbSerial.usbEventStream?.listen((event) {
        if (event.event == UsbEvent.ACTION_USB_DETACHED) {
          disconnect();
        }
      });

      _setState(ConnectionState.connected);
      return true;
    } catch (e) {
      _setState(ConnectionState.error);
      return false;
    }
  }

  /// Disconnects from the current device.
  Future<void> disconnect() async {
    await _inputSub?.cancel();
    await _eventSub?.cancel();
    _inputSub = null;
    _eventSub = null;
    await _port?.close();
    _port = null;
    _buffer.clear();
    _setState(ConnectionState.disconnected);
  }

  /// Sends a pre-built packet (raw bytes).
  Future<bool> sendRaw(List<int> bytes) async {
    if (_port == null || _state != ConnectionState.connected) return false;
    try {
      await _port!.write(Uint8List.fromList(bytes));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Builds and sends a typed packet.
  Future<bool> sendPacket(int type, List<int> payload) async {
    final packet = PacketBuilder.build(type, payload);
    return sendRaw(packet);
  }

  void _onData(Uint8List data) {
    _rawBytesController.add(data.toList());
    _buffer.addAll(data);
    _tryParsePackets();
  }

  void _tryParsePackets() {
    while (true) {
      // Find START byte
      final startIdx = _buffer.indexOf(AppConstants.packetStart);
      if (startIdx == -1) {
        _buffer.clear();
        return;
      }
      if (startIdx > 0) _buffer.removeRange(0, startIdx);

      // Need at least 7 bytes to determine length
      if (_buffer.length < 7) return;

      final length = (_buffer[2] << 8) | _buffer[3];
      final expectedSize = 7 + length;

      if (_buffer.length < expectedSize) return;

      final packetBytes = _buffer.sublist(0, expectedSize);
      _buffer.removeRange(0, expectedSize);

      final parsed = PacketBuilder.parse(packetBytes);
      if (parsed != null) {
        _packetController.add(parsed);
      }
      // If parse fails, we already removed those bytes and will try again
    }
  }

  Future<void> dispose() async {
    await disconnect();
    await _connectionStateController.close();
    await _packetController.close();
    await _rawBytesController.close();
    await _devicesController.close();
  }
}
