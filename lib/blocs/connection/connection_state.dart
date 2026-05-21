import 'package:equatable/equatable.dart';
import '../../services/serial_service.dart';
import '../../core/constants/app_constants.dart';

class ConnectionBlocState extends Equatable {
  final ConnectionState connectionState;
  final List<SerialDevice> devices;
  final SerialDevice? connectedDevice;
  final int selectedBaudRate;
  final String? errorMessage;
  final bool isScanning;

  const ConnectionBlocState({
    this.connectionState = ConnectionState.disconnected,
    this.devices = const [],
    this.connectedDevice,
    this.selectedBaudRate = AppConstants.defaultBaudRate,
    this.errorMessage,
    this.isScanning = false,
  });

  bool get isConnected => connectionState == ConnectionState.connected;
  bool get isConnecting => connectionState == ConnectionState.connecting;

  ConnectionBlocState copyWith({
    ConnectionState? connectionState,
    List<SerialDevice>? devices,
    SerialDevice? connectedDevice,
    int? selectedBaudRate,
    String? errorMessage,
    bool? isScanning,
    bool clearConnectedDevice = false,
    bool clearError = false,
  }) {
    return ConnectionBlocState(
      connectionState: connectionState ?? this.connectionState,
      devices: devices ?? this.devices,
      connectedDevice: clearConnectedDevice ? null : (connectedDevice ?? this.connectedDevice),
      selectedBaudRate: selectedBaudRate ?? this.selectedBaudRate,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isScanning: isScanning ?? this.isScanning,
    );
  }

  @override
  List<Object?> get props => [
        connectionState,
        devices,
        connectedDevice,
        selectedBaudRate,
        errorMessage,
        isScanning,
      ];
}
