import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import '../../blocs/chat/chat_bloc.dart';
import '../../blocs/chat/chat_event.dart';
import '../../blocs/chat/chat_state.dart';
import '../../blocs/connection/connection_bloc.dart';
import '../../blocs/connection/connection_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/file_utils.dart';
import '../../models/message_model.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/transfer_progress_bar.dart';

class ImageTransferScreen extends StatefulWidget {
  const ImageTransferScreen({super.key});

  @override
  State<ImageTransferScreen> createState() => _ImageTransferScreenState();
}

class _ImageTransferScreenState extends State<ImageTransferScreen> {
  String? _selectedImagePath;
  int? _selectedImageSize;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 70,
    );
    if (picked != null) {
      final file = File(picked.path);
      final size = await file.length();
      setState(() {
        _selectedImagePath = picked.path;
        _selectedImageSize = size;
      });
    }
  }

  void _sendImage() {
    if (_selectedImagePath != null) {
      context.read<ChatBloc>().add(SendImageEvent(_selectedImagePath!));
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
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _buildImagePreview(),
                      const SizedBox(height: 20),
                      _buildPickButtons(),
                      const SizedBox(height: 20),
                      _buildTransferProgress(),
                      const SizedBox(height: 20),
                      _buildReceivedImages(),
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
          const Icon(Icons.image, color: AppTheme.primaryColor, size: 22),
          const SizedBox(width: 12),
          const Text(
            'Image Transfer',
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

  Widget _buildImagePreview() {
    return Container(
      height: 260,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _selectedImagePath != null
              ? AppTheme.primaryColor.withOpacity(0.4)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: _selectedImagePath != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(_selectedImagePath!),
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.7),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline,
                              color: Colors.white70, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            _selectedImageSize != null
                                ? FileUtils.formatFileSize(_selectedImageSize!)
                                : '',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 64,
                  color: AppTheme.textSecondary.withOpacity(0.4),
                ),
                const SizedBox(height: 12),
                const Text(
                  'No image selected',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 15),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pick from gallery or take a photo',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildPickButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pickImage(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Gallery'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pickImage(ImageSource.camera),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Camera'),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms);
  }

  Widget _buildTransferProgress() {
    return BlocBuilder<ChatBloc, ChatBlocState>(
      builder: (context, state) {
        final connState = context.read<ConnectionBloc>().state;
        return Column(
          children: [
            if (state.transferProgress != null)
              TransferProgressBar(
                progress: state.transferProgress!,
                label: 'Sending image...',
              ).animate().fadeIn(),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_selectedImagePath != null &&
                        connState.isConnected &&
                        state.transferProgress == null)
                    ? _sendImage
                    : null,
                icon: const Icon(Icons.send),
                label: Text(
                  state.transferProgress != null
                      ? 'Sending...'
                      : 'Send Image',
                ),
              ),
            ),
          ],
        );
      },
    ).animate().fadeIn(delay: 300.ms);
  }

  Widget _buildReceivedImages() {
    return BlocBuilder<ChatBloc, ChatBlocState>(
      builder: (context, state) {
        final imageMessages = state.messages
            .where((m) =>
                m.type == MessageType.image &&
                m.direction == MessageDirection.received)
            .toList();

        if (imageMessages.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RECEIVED IMAGES',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: imageMessages.length,
              itemBuilder: (context, index) {
                final msg = imageMessages[index];
                return GestureDetector(
                  onTap: () => _showFullImage(context, msg),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: msg.imagePath != null
                        ? Image.file(File(msg.imagePath!), fit: BoxFit.cover)
                        : msg.imageBytes != null
                            ? Image.memory(
                                Uint8List.fromList(msg.imageBytes!),
                                fit: BoxFit.cover,
                              )
                            : Container(color: AppTheme.cardDark),
                  ),
                ).animate().fadeIn(
                      delay: Duration(milliseconds: 50 * index),
                    );
              },
            ),
          ],
        );
      },
    );
  }

  void _showFullImage(BuildContext context, ChatMessage msg) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: Center(
          child: InteractiveViewer(
            child: msg.imagePath != null
                ? Image.file(File(msg.imagePath!))
                : Image.memory(Uint8List.fromList(msg.imageBytes!)),
          ),
        ),
      ),
    ));
  }
}
