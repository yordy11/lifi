import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/serial_service.dart' as serial;
import 'connection_event.dart';
import 'connection_state.dart';

class ConnectionBloc extends Bloc<ConnectionEvent, ConnectionBlocState> {
  final serial.SerialService _serialService;
  StreamSubscription<serial.ConnectionState>? _connectionSub;

  ConnectionBloc({required serial.SerialService serialService})
      : _serialService = serialService,
        super(const ConnectionBlocState()) {
    on<ScanDevicesEvent>(_onScan);
    on<ConnectDeviceEvent>(_onConnect);
    on<DisconnectDeviceEvent>(_onDisconnect);
    on<BaudRateChangedEvent>(_onBaudRateChanged);
    on<ConnectionStateChangedEvent>(_onConnectionStateChanged);

    _connectionSub = _serialService.connectionStateStream.listen((s) {
      add(ConnectionStateChangedEvent(s));
    });
  }

  Future<void> _onScan(
      ScanDevicesEvent event, Emitter<ConnectionBlocState> emit) async {
    emit(state.copyWith(isScanning: true, clearError: true));
    final devices = await _serialService.listDevices();
    emit(state.copyWith(devices: devices, isScanning: false));
  }

  Future<void> _onConnect(
      ConnectDeviceEvent event, Emitter<ConnectionBlocState> emit) async {
    emit(state.copyWith(
      connectionState: serial.ConnectionState.connecting,
      clearError: true,
    ));
    final success = await _serialService.connect(
      event.device,
      baudRate: event.baudRate,
    );
    if (!success) {
      emit(state.copyWith(
        connectionState: serial.ConnectionState.error,
        errorMessage: 'Failed to connect to ${event.device.name}',
      ));
    } else {
      emit(state.copyWith(
        connectionState: serial.ConnectionState.connected,
        connectedDevice: event.device,
        selectedBaudRate: event.baudRate,
      ));
    }
  }

  Future<void> _onDisconnect(
      DisconnectDeviceEvent event, Emitter<ConnectionBlocState> emit) async {
    await _serialService.disconnect();
    emit(state.copyWith(
      connectionState: serial.ConnectionState.disconnected,
      clearConnectedDevice: true,
    ));
  }

  void _onBaudRateChanged(
      BaudRateChangedEvent event, Emitter<ConnectionBlocState> emit) {
    emit(state.copyWith(selectedBaudRate: event.baudRate));
  }

  void _onConnectionStateChanged(
      ConnectionStateChangedEvent event, Emitter<ConnectionBlocState> emit) {
    if (event.state == serial.ConnectionState.disconnected &&
        state.connectionState == serial.ConnectionState.connected) {
      emit(state.copyWith(
        connectionState: serial.ConnectionState.disconnected,
        clearConnectedDevice: true,
        errorMessage: 'Device disconnected',
      ));
    }
  }

  @override
  Future<void> close() async {
    await _connectionSub?.cancel();
    return super.close();
  }
}
