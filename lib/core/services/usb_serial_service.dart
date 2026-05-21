import 'dart:async';
import 'dart:typed_data';
import 'package:usb_serial/usb_serial.dart';
import 'package:lifi/core/models/device_model.dart';
import 'package:lifi/core/models/lifi_packet.dart';
import 'package:lifi/core/protocol/packet_parser.dart';
import 'package:lifi/core/services/communication_service.dart';

/// USB OTG serial backend using the usb_serial package.
class UsbSerialService implements CommunicationService {
  UsbPort?  _port;
  StreamSubscription<Uint8List>? _rxSub;
  StreamSubscription<UsbEvent>?  _eventSub;

  final _packetCtrl = StreamController<LifiPacket>.broadcast();
  final _rawCtrl    = StreamController<Uint8List>.broadcast();

  late final PacketParser _parser;
  bool _connected = false;

  UsbSerialService() {
    _parser = PacketParser(onPacket: (pkt) {
      if (!_packetCtrl.isClosed) _packetCtrl.add(pkt);
    });

    // Listen for USB detach events
    _eventSub = UsbSerial.usbEventStream?.listen((event) {
      if (event.event == UsbEvent.ACTION_USB_DETACHED && _connected) {
        _handleDisconnect();
      }
    });
  }

  @override
  Stream<LifiPacket> get packetStream => _packetCtrl.stream;

  @override
  Stream<Uint8List> get rawRxStream => _rawCtrl.stream;

  @override
  bool get isConnected => _connected;

  @override
  Future<List<DeviceModel>> discoverDevices() async {
    final devices = await UsbSerial.listDevices();
    return devices.map((d) => DeviceModel(
      deviceId:         d.deviceId.toString(),
      productName:      d.productName ?? 'Unknown',
      manufacturerName: d.manufacturerName ?? '',
      vendorId:         d.vid ?? 0,
      productId:        d.pid ?? 0,
    )).toList();
  }

  @override
  Future<void> connect(DeviceModel device, int baudRate) async {
    // Find the matching UsbDevice
    final devices  = await UsbSerial.listDevices();
    final target   = devices.firstWhere(
      (d) => d.deviceId.toString() == device.deviceId,
    );

    final port = await target.create();
    if (port == null) throw Exception('Could not create port for ${device.displayName}');

    final opened = await port.open();
    if (!opened) throw Exception('Failed to open port for ${device.displayName}');

    await port.setPortParameters(
      baudRate,
      UsbPort.DATABITS_8,
      UsbPort.STOPBITS_1,
      UsbPort.PARITY_NONE,
    );

    _port = port;
    _parser.reset();
    _connected = true;

    _rxSub = port.inputStream?.listen((data) {
      if (!_rawCtrl.isClosed) _rawCtrl.add(data);
      _parser.addBytes(data);
    }, onError: (_) => _handleDisconnect());
  }

  @override
  Future<void> disconnect() async {
    await _rxSub?.cancel();
    _rxSub = null;
    await _port?.close();
    _port = null;
    _connected = false;
    _parser.reset();
  }

  @override
  Future<void> sendRaw(Uint8List bytes) async {
    if (_port == null || !_connected) {
      throw Exception('Not connected');
    }
    await _port!.write(bytes);
  }

  void _handleDisconnect() {
    _port = null;
    _connected = false;
    _rxSub?.cancel();
    _rxSub = null;
    _parser.reset();
  }

  @override
  void dispose() {
    _rxSub?.cancel();
    _eventSub?.cancel();
    _port?.close();
    _packetCtrl.close();
    _rawCtrl.close();
  }
}
