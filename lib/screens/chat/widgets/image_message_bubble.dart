import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/file_utils.dart';
import '../../../models/message_model.dart';

class ImageMessageBubble extends StatefulWidget {
  final ChatMessage message;

  const ImageMessageBubble({super.key, required this.message});

  @override
  State<ImageMessageBubble> createState() => _ImageMessageBubbleState();
}

class _ImageMessageBubbleState extends State<ImageMessageBubble> {
  String? _savedPath;

  @override
  void initState() {
    super.initState();
    _saveIfNeeded();
  }

  Future<void> _saveIfNeeded() async {
    if (widget.message.imagePath != null) {
      setState(() => _savedPath = widget.message.imagePath);
      return;
    }
    if (widget.message.imageBytes != null) {
      final path = await FileUtils.saveImage(widget.message.imageBytes!);
      if (mounted) setState(() => _savedPath = path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSent = widget.message.direction == MessageDirection.sent;

    return Align(
      alignment: isSent ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.65,
        ),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isSent ? 16 : 4),
            bottomRight: Radius.circular(isSent ? 4 : 16),
          ),
          border: Border.all(
            color: isSent
                ? AppTheme.primaryColor.withOpacity(0.4)
                : Colors.white.withOpacity(0.08),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(15),
            topRight: const Radius.circular(15),
            bottomLeft: Radius.circular(isSent ? 15 : 3),
            bottomRight: Radius.circular(isSent ? 3 : 15),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildImage(),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.image,
                          size: 12,
                          color: isSent
                              ? AppTheme.primaryColor
                              : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Image',
                          style: TextStyle(
                            color: isSent
                                ? AppTheme.primaryColor
                                : AppTheme.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      DateFormat('HH:mm').format(widget.message.timestamp),
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (_savedPath != null) {
      return GestureDetector(
        onTap: () => _showFullImage(context, _savedPath!),
        child: Image.file(
          File(_savedPath!),
          fit: BoxFit.cover,
          height: 200,
          errorBuilder: (_, __, ___) => _placeholder(),
        ),
      );
    }
    if (widget.message.imageBytes != null) {
      return GestureDetector(
        onTap: () => _showFullImageBytes(context, widget.message.imageBytes!),
        child: Image.memory(
          Uint8List.fromList(widget.message.imageBytes!),
          fit: BoxFit.cover,
          height: 200,
          errorBuilder: (_, __, ___) => _placeholder(),
        ),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      height: 120,
      color: AppTheme.backgroundDark,
      child: const Center(
        child: Icon(Icons.broken_image, color: AppTheme.textSecondary, size: 40),
      ),
    );
  }

  void _showFullImage(BuildContext context, String path) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _FullImageView(imagePath: path),
    ));
  }

  void _showFullImageBytes(BuildContext context, List<int> bytes) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _FullImageView(imageBytes: bytes),
    ));
  }
}

class _FullImageView extends StatelessWidget {
  final String? imagePath;
  final List<int>? imageBytes;

  const _FullImageView({this.imagePath, this.imageBytes});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: InteractiveViewer(
          child: imagePath != null
              ? Image.file(File(imagePath!))
              : Image.memory(Uint8List.fromList(imageBytes!)),
        ),
      ),
    );
  }
}
