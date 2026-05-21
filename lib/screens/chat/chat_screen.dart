import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../blocs/chat/chat_bloc.dart';
import '../../blocs/chat/chat_event.dart';
import '../../blocs/chat/chat_state.dart';
import '../../blocs/connection/connection_bloc.dart';
import '../../blocs/connection/connection_event.dart';
import '../../blocs/connection/connection_state.dart';
import '../../core/theme/app_theme.dart';
import '../../models/message_model.dart';
import '../../services/audio_service.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/status_indicator.dart';
import '../../widgets/transfer_progress_bar.dart';
import 'widgets/audio_message_bubble.dart';
import 'widgets/image_message_bubble.dart';
import 'widgets/text_message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AudioService _audioService = AudioService();
  bool _isRecording = false;
  DateTime? _recordingStart;

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _audioService.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickAndSendImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (picked != null && mounted) {
      context.read<ChatBloc>().add(SendImageEvent(picked.path));
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final bytes = await _audioService.stopRecording();
      final duration = _recordingStart != null
          ? DateTime.now().difference(_recordingStart!)
          : Duration.zero;
      setState(() {
        _isRecording = false;
        _recordingStart = null;
      });
      if (bytes != null && mounted) {
        context.read<ChatBloc>().add(
              SendAudioEvent(audioBytes: bytes, duration: duration),
            );
      }
    } else {
      final started = await _audioService.startRecording();
      if (started) {
        setState(() {
          _isRecording = true;
          _recordingStart = DateTime.now();
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Microphone permission required'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              BlocBuilder<ChatBloc, ChatBlocState>(
                builder: (context, state) {
                  if (state.transferProgress != null) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: TransferProgressBar(
                        progress: state.transferProgress!,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              Expanded(child: _buildMessageList()),
              _buildInputBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return BlocBuilder<ConnectionBloc, ConnectionBlocState>(
      builder: (context, connState) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark,
            border: Border(
              bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
            ),
          ),
          child: Row(
            children: [
              StatusIndicator(
                connectionState: connState.connectionState,
                deviceName: connState.connectedDevice?.name,
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: AppTheme.textSecondary),
                tooltip: 'Clear chat',
                onPressed: () =>
                    context.read<ChatBloc>().add(const ClearChatEvent()),
              ),
              IconButton(
                icon: const Icon(Icons.link_off, color: AppTheme.errorColor),
                tooltip: 'Disconnect',
                onPressed: () => context
                    .read<ConnectionBloc>()
                    .add(const DisconnectDeviceEvent()),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessageList() {
    return BlocConsumer<ChatBloc, ChatBlocState>(
      listener: (context, state) => _scrollToBottom(),
      builder: (context, state) {
        if (state.messages.isEmpty) {
          return _buildEmptyChat();
        }
        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          itemCount: state.messages.length,
          itemBuilder: (context, index) {
            final msg = state.messages[index];
            final showDate = index == 0 ||
                !_isSameDay(
                    state.messages[index - 1].timestamp, msg.timestamp);
            return Column(
              children: [
                if (showDate) _buildDateDivider(msg.timestamp),
                _buildMessageBubble(msg, index),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyChat() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 64,
            color: AppTheme.textSecondary.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          const Text(
            'No messages yet',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Send a text, image, or audio message',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildDateDivider(DateTime date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
              child: Divider(color: Colors.white.withOpacity(0.08))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              DateFormat('MMM d, yyyy').format(date),
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 11),
            ),
          ),
          Expanded(
              child: Divider(color: Colors.white.withOpacity(0.08))),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, int index) {
    Widget bubble;
    switch (msg.type) {
      case MessageType.text:
        bubble = TextMessageBubble(message: msg);
        break;
      case MessageType.image:
        bubble = ImageMessageBubble(message: msg);
        break;
      case MessageType.audio:
        bubble = AudioMessageBubble(
            message: msg, audioService: _audioService);
        break;
    }
    return bubble
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.1, end: 0);
  }

  Widget _buildInputBar() {
    return BlocBuilder<ConnectionBloc, ConnectionBlocState>(
      builder: (context, connState) {
        final enabled = connState.isConnected;
        return Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark,
            border: Border(
              top: BorderSide(color: Colors.white.withOpacity(0.06)),
            ),
          ),
          child: Row(
            children: [
              // Image picker
              _InputIconButton(
                icon: Icons.image_outlined,
                onTap: enabled ? _pickAndSendImage : null,
                tooltip: 'Send image',
              ),
              const SizedBox(width: 8),
              // Text field
              Expanded(
                child: TextField(
                  controller: _textController,
                  enabled: enabled,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: InputDecoration(
                    hintText: enabled
                        ? 'Type a message...'
                        : 'Connect a device first',
                    hintStyle:
                        const TextStyle(color: AppTheme.textSecondary),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    isDense: true,
                  ),
                  onSubmitted: enabled ? _sendText : null,
                  textInputAction: TextInputAction.send,
                ),
              ),
              const SizedBox(width: 8),
              // Audio record button
              GestureDetector(
                onTap: enabled ? _toggleRecording : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _isRecording
                        ? AppTheme.errorColor.withOpacity(0.2)
                        : AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _isRecording
                          ? AppTheme.errorColor
                          : Colors.white.withOpacity(0.08),
                    ),
                  ),
                  child: Icon(
                    _isRecording ? Icons.stop : Icons.mic,
                    color: _isRecording
                        ? AppTheme.errorColor
                        : (enabled
                            ? AppTheme.textPrimary
                            : AppTheme.textSecondary),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Send button
              GestureDetector(
                onTap: enabled ? () => _sendText(_textController.text) : null,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: enabled
                        ? const LinearGradient(
                            colors: [
                              AppTheme.primaryColor,
                              AppTheme.secondaryColor
                            ],
                          )
                        : null,
                    color: enabled ? null : AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.send,
                    color: enabled ? Colors.black : AppTheme.textSecondary,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _sendText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    context.read<ChatBloc>().add(SendTextMessageEvent(trimmed));
    _textController.clear();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _InputIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;

  const _InputIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.cardDark,
            borderRadius: BorderRadius.circular(10),
            border:
                Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Icon(
            icon,
            color: onTap != null
                ? AppTheme.textPrimary
                : AppTheme.textSecondary,
            size: 20,
          ),
        ),
      ),
    );
  }
}
