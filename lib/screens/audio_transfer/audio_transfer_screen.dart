import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../blocs/chat/chat_bloc.dart';
import '../../blocs/chat/chat_event.dart';
import '../../blocs/chat/chat_state.dart';
import '../../blocs/connection/connection_bloc.dart';
import '../../blocs/connection/connection_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/file_utils.dart';
import '../../models/message_model.dart';
import '../../services/audio_service.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/transfer_progress_bar.dart';

class AudioTransferScreen extends StatefulWidget {
  const AudioTransferScreen({super.key});

  @override
  State<AudioTransferScreen> createState() => _AudioTransferScreenState();
}

class _AudioTransferScreenState extends State<AudioTransferScreen>
    with SingleTickerProviderStateMixin {
  final AudioService _audioService = AudioService();
  bool _isRecording = false;
  DateTime? _recordingStart;
  Duration _recordingDuration = Duration.zero;
  Timer? _recordingTimer;
  List<int>? _recordedBytes;
  Duration? _recordedDuration;

  // Waveform animation
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _waveController.dispose();
    _audioService.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    final started = await _audioService.startRecording();
    if (!started) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission required'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
      return;
    }
    setState(() {
      _isRecording = true;
      _recordingStart = DateTime.now();
      _recordingDuration = Duration.zero;
      _recordedBytes = null;
      _recordedDuration = null;
    });
    _waveController.repeat(reverse: true);
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _recordingStart != null) {
        setState(() {
          _recordingDuration = DateTime.now().difference(_recordingStart!);
        });
      }
    });
  }

  Future<void> _stopRecording() async {
    _recordingTimer?.cancel();
    _waveController.stop();
    final bytes = await _audioService.stopRecording();
    final duration = _recordingStart != null
        ? DateTime.now().difference(_recordingStart!)
        : Duration.zero;
    setState(() {
      _isRecording = false;
      _recordedBytes = bytes;
      _recordedDuration = duration;
    });
  }

  Future<void> _cancelRecording() async {
    _recordingTimer?.cancel();
    _waveController.stop();
    await _audioService.cancelRecording();
    setState(() {
      _isRecording = false;
      _recordingDuration = Duration.zero;
    });
  }

  void _sendRecording() {
    if (_recordedBytes != null && _recordedDuration != null) {
      context.read<ChatBloc>().add(SendAudioEvent(
            audioBytes: _recordedBytes!,
            duration: _recordedDuration!,
          ));
      setState(() {
        _recordedBytes = null;
        _recordedDuration = null;
      });
    }
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildRecordingPanel(),
                      const SizedBox(height: 24),
                      _buildTransferProgress(),
                      const SizedBox(height: 24),
                      _buildReceivedAudioList(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.mic, color: AppTheme.primaryColor, size: 22),
          const SizedBox(width: 12),
          const Text(
            'Audio Transfer',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          BlocBuilder<ConnectionBloc, ConnectionBlocState>(
            builder: (context, state) => Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: state.isConnected
                    ? AppTheme.successColor.withOpacity(0.15)
                    : AppTheme.errorColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                state.isConnected ? 'Connected' : 'Disconnected',
                style: TextStyle(
                  color: state.isConnected
                      ? AppTheme.successColor
                      : AppTheme.errorColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingPanel() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isRecording
              ? AppTheme.errorColor.withOpacity(0.4)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        children: [
          // Waveform / mic icon
          AnimatedBuilder(
            animation: _waveController,
            builder: (context, child) {
              return Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isRecording
                      ? AppTheme.errorColor
                          .withOpacity(0.1 + _waveController.value * 0.1)
                      : AppTheme.primaryColor.withOpacity(0.1),
                  border: Border.all(
                    color: _isRecording
                        ? AppTheme.errorColor
                            .withOpacity(0.3 + _waveController.value * 0.3)
                        : AppTheme.primaryColor.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Icon(
                  _isRecording ? Icons.mic : Icons.mic_none,
                  size: 48,
                  color: _isRecording
                      ? AppTheme.errorColor
                      : AppTheme.primaryColor,
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Timer
          Text(
            _isRecording
                ? _formatDuration(_recordingDuration)
                : _recordedDuration != null
                    ? 'Recorded: ${_formatDuration(_recordedDuration!)}'
                    : 'Tap to record',
            style: TextStyle(
              color: _isRecording ? AppTheme.errorColor : AppTheme.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isRecording
                ? 'Recording in progress...'
                : _recordedBytes != null
                    ? '${FileUtils.formatFileSize(_recordedBytes!.length)} ready to send'
                    : 'Press the button below to start',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),

          // Controls
          if (!_isRecording && _recordedBytes == null)
            ElevatedButton.icon(
              onPressed: _startRecording,
              icon: const Icon(Icons.fiber_manual_record),
              label: const Text('Start Recording'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                foregroundColor: Colors.white,
              ),
            )
          else if (_isRecording)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _cancelRecording,
                  icon: const Icon(Icons.close),
                  label: const Text('Cancel'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textSecondary,
                    side: const BorderSide(color: AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: _stopRecording,
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.errorColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _recordedBytes = null;
                      _recordedDuration = null;
                    });
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Re-record'),
                ),
                const SizedBox(width: 16),
                BlocBuilder<ConnectionBloc, ConnectionBlocState>(
                  builder: (context, connState) => ElevatedButton.icon(
                    onPressed: connState.isConnected ? _sendRecording : null,
                    icon: const Icon(Icons.send),
                    label: const Text('Send'),
                  ),
                ),
              ],
            ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildTransferProgress() {
    return BlocBuilder<ChatBloc, ChatBlocState>(
      builder: (context, state) {
        if (state.transferProgress == null) return const SizedBox.shrink();
        return TransferProgressBar(
          progress: state.transferProgress!,
          label: 'Sending audio...',
        ).animate().fadeIn();
      },
    );
  }

  Widget _buildReceivedAudioList() {
    return BlocBuilder<ChatBloc, ChatBlocState>(
      builder: (context, state) {
        final audioMessages = state.messages
            .where((m) =>
                m.type == MessageType.audio &&
                m.direction == MessageDirection.received)
            .toList()
            .reversed
            .toList();

        if (audioMessages.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RECEIVED AUDIO',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            ...audioMessages.asMap().entries.map((entry) {
              final msg = entry.value;
              return _ReceivedAudioCard(message: msg)
                  .animate()
                  .fadeIn(delay: Duration(milliseconds: 50 * entry.key));
            }),
          ],
        );
      },
    );
  }
}

class _ReceivedAudioCard extends StatefulWidget {
  final ChatMessage message;

  const _ReceivedAudioCard({required this.message});

  @override
  State<_ReceivedAudioCard> createState() => _ReceivedAudioCardState();
}

class _ReceivedAudioCardState extends State<_ReceivedAudioCard> {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _audioPath;
  StreamSubscription? _posSub;
  StreamSubscription? _stateSub;

  @override
  void initState() {
    super.initState();
    _initAudio();
    _posSub = _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _stateSub = _player.onPlayerStateChanged.listen((s) {
      if (mounted) {
        setState(() => _isPlaying = s == PlayerState.playing);
        if (s == PlayerState.completed) {
          setState(() => _position = Duration.zero);
        }
      }
    });
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
  }

  Future<void> _initAudio() async {
    if (widget.message.audioPath != null) {
      _audioPath = widget.message.audioPath;
    } else if (widget.message.audioBytes != null) {
      _audioPath = await FileUtils.saveAudio(widget.message.audioBytes!);
    }
    if (widget.message.audioDuration != null) {
      setState(() => _duration = widget.message.audioDuration!);
    }
  }

  Future<void> _toggle() async {
    if (_isPlaying) {
      await _player.pause();
    } else if (_audioPath != null) {
      if (_position >= _duration && _duration > Duration.zero) {
        await _player.seek(Duration.zero);
      }
      await _player.play(DeviceFileSource(_audioPath!));
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _duration.inMilliseconds > 0
        ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _toggle,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.15),
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.primaryColor.withOpacity(0.4)),
              ),
              child: Icon(
                _isPlaying ? Icons.pause : Icons.play_arrow,
                color: AppTheme.primaryColor,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 3,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 12),
                    activeTrackColor: AppTheme.primaryColor,
                    inactiveTrackColor:
                        AppTheme.textSecondary.withOpacity(0.3),
                    thumbColor: AppTheme.primaryColor,
                  ),
                  child: Slider(
                    value: progress,
                    onChanged: (v) {
                      if (_duration > Duration.zero) {
                        _player.seek(Duration(
                            milliseconds:
                                (v * _duration.inMilliseconds).toInt()));
                      }
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(_position),
                          style: const TextStyle(
                              color: AppTheme.textSecondary, fontSize: 10)),
                      Text(_fmt(_duration),
                          style: const TextStyle(
                              color: AppTheme.textSecondary, fontSize: 10)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Received',
            style: TextStyle(
              color: AppTheme.successColor.withOpacity(0.8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
