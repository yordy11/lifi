import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../blocs/connection/connection_bloc.dart';
import '../../blocs/connection/connection_event.dart';
import '../../blocs/connection/connection_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../services/serial_service.dart' as serial;
import '../../widgets/gradient_background.dart';
import '../../widgets/status_indicator.dart';

class ConnectionScreen extends StatefulWidget {
  final VoidCallback onConnected;

  const ConnectionScreen({super.key, required this.onConnected});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  @override
  void initState() {
    super.initState();
    // Auto-scan on open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ConnectionBloc>().add(const ScanDevicesEvent());
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ConnectionBloc, ConnectionBlocState>(
      listener: (context, state) {
        if (state.isConnected) {
          widget.onConnected();
        }
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          body: GradientBackground(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(state),
                    const SizedBox(height: 32),
                    _buildBaudRateSelector(context, state),
                    const SizedBox(height: 24),
                    _buildDeviceList(context, state),
                    const SizedBox(height: 16),
                    _buildScanButton(context, state),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(ConnectionBlocState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.usb, color: Colors.black, size: 28),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.appName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                ),
                const Text(
                  'USB OTG Serial Bridge',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ],
        ).animate().fadeIn(duration: 600.ms).slideX(begin: -0.2),
        const SizedBox(height: 24),
        StatusIndicator(
          connectionState: state.connectionState,
          deviceName: state.connectedDevice?.name,
        ).animate().fadeIn(delay: 200.ms),
      ],
    );
  }

  Widget _buildBaudRateSelector(
      BuildContext context, ConnectionBlocState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BAUD RATE',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: AppConstants.baudRates.map((rate) {
            final selected = state.selectedBaudRate == rate;
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: () => context
                    .read<ConnectionBloc>()
                    .add(BaudRateChangedEvent(rate)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppTheme.primaryColor.withOpacity(0.15)
                        : AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected
                          ? AppTheme.primaryColor
                          : Colors.white.withOpacity(0.08),
                    ),
                  ),
                  child: Text(
                    '$rate bps',
                    style: TextStyle(
                      color: selected
                          ? AppTheme.primaryColor
                          : AppTheme.textSecondary,
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    ).animate().fadeIn(delay: 300.ms);
  }

  Widget _buildDeviceList(BuildContext context, ConnectionBlocState state) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'USB DEVICES',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              if (state.isScanning)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.primaryColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: state.devices.isEmpty
                ? _buildEmptyDevices(state)
                : ListView.separated(
                    itemCount: state.devices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final device = state.devices[index];
                      final isConnected =
                          state.connectedDevice?.device.deviceId ==
                              device.device.deviceId;
                      return _DeviceCard(
                        device: device,
                        isConnected: isConnected,
                        isConnecting: state.isConnecting,
                        baudRate: state.selectedBaudRate,
                      ).animate().fadeIn(
                            delay: Duration(milliseconds: 100 * index),
                          );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDevices(ConnectionBlocState state) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.usb_off,
            size: 64,
            color: AppTheme.textSecondary.withOpacity(0.4),
          ),
          const SizedBox(height: 16),
          Text(
            state.isScanning ? 'Scanning...' : 'No USB devices found',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Connect your Arduino via USB OTG\nand tap Scan',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanButton(BuildContext context, ConnectionBlocState state) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: state.isScanning
            ? null
            : () =>
                context.read<ConnectionBloc>().add(const ScanDevicesEvent()),
        icon: const Icon(Icons.refresh),
        label: Text(state.isScanning ? 'Scanning...' : 'Scan for Devices'),
      ),
    ).animate().fadeIn(delay: 400.ms);
  }
}

class _DeviceCard extends StatelessWidget {
  final serial.SerialDevice device;
  final bool isConnected;
  final bool isConnecting;
  final int baudRate;

  const _DeviceCard({
    required this.device,
    required this.isConnected,
    required this.isConnecting,
    required this.baudRate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isConnected
              ? AppTheme.successColor.withOpacity(0.5)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isConnected
                ? AppTheme.successColor.withOpacity(0.15)
                : AppTheme.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.developer_board,
            color: isConnected ? AppTheme.successColor : AppTheme.primaryColor,
            size: 22,
          ),
        ),
        title: Text(
          device.name,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          'VID: ${device.vendorId.toRadixString(16).toUpperCase().padLeft(4, '0')}  '
          'PID: ${device.productId.toRadixString(16).toUpperCase().padLeft(4, '0')}',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12,
          ),
        ),
        trailing: isConnected
            ? OutlinedButton(
                onPressed: isConnecting
                    ? null
                    : () => context
                        .read<ConnectionBloc>()
                        .add(const DisconnectDeviceEvent()),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorColor,
                  side: const BorderSide(color: AppTheme.errorColor),
                ),
                child: const Text('Disconnect'),
              )
            : ElevatedButton(
                onPressed: isConnecting
                    ? null
                    : () => context.read<ConnectionBloc>().add(
                          ConnectDeviceEvent(
                              device: device, baudRate: baudRate),
                        ),
                child: isConnecting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black,
                        ),
                      )
                    : const Text('Connect'),
              ),
      ),
    );
  }
}
