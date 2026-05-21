import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme/app_theme.dart';
import '../services/serial_service.dart' as serial;

class StatusIndicator extends StatelessWidget {
  final serial.ConnectionState connectionState;
  final String? deviceName;

  const StatusIndicator({
    super.key,
    required this.connectionState,
    this.deviceName,
  });

  @override
  Widget build(BuildContext context) {
    final (color, label, pulse) = switch (connectionState) {
      serial.ConnectionState.connected => (AppTheme.successColor, 'Connected', true),
      serial.ConnectionState.connecting => (AppTheme.warningColor, 'Connecting...', true),
      serial.ConnectionState.error => (AppTheme.errorColor, 'Error', false),
      serial.ConnectionState.disconnected => (AppTheme.textSecondary, 'Disconnected', false),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Dot(color: color, pulse: pulse),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (deviceName != null)
              Text(
                deviceName!,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final bool pulse;

  const _Dot({required this.color, required this.pulse});

  @override
  Widget build(BuildContext context) {
    Widget dot = Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: color.withOpacity(0.5), blurRadius: 6)],
      ),
    );

    if (pulse) {
      dot = dot
          .animate(onPlay: (c) => c.repeat())
          .scaleXY(begin: 1.0, end: 1.4, duration: 800.ms)
          .then()
          .scaleXY(begin: 1.4, end: 1.0, duration: 800.ms);
    }

    return dot;
  }
}
