import 'package:equatable/equatable.dart';
import '../../services/serial_service.dart';

abstract class ConnectionEvent extends Equatable {
  const ConnectionEvent();
  @override
  List<Object?> get props => [];
}

class ScanDevicesEvent extends ConnectionEvent {
  const ScanDevicesEvent();
}

class ConnectDeviceEvent extends ConnectionEvent {
  final SerialDevice device;
  final int baudRate;
  const ConnectDeviceEvent({required this.device, required this.baudRate});
  @override
  List<Object?> get props => [device, baudRate];
}

class DisconnectDeviceEvent extends ConnectionEvent {
  const DisconnectDeviceEvent();
}

class BaudRateChangedEvent extends ConnectionEvent {
  final int baudRate;
  const BaudRateChangedEvent(this.baudRate);
  @override
  List<Object?> get props => [baudRate];
}

class ConnectionStateChangedEvent extends ConnectionEvent {
  final ConnectionState state;
  const ConnectionStateChangedEvent(this.state);
  @override
  List<Object?> get props => [state];
}
