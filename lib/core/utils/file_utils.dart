import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

class FileUtils {
  FileUtils._();

  static Future<Directory> getAudioDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/lifi_audio');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<Directory> getImageDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/lifi_images');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static String timestampedFileName(String prefix, String extension) {
    final now = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return '${prefix}_$now.$extension';
  }

  static Future<String> saveAudio(List<int> bytes) async {
    final dir = await getAudioDirectory();
    final name = timestampedFileName('audio', 'm4a');
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  static Future<String> saveImage(List<int> bytes) async {
    final dir = await getImageDirectory();
    final name = timestampedFileName('image', 'jpg');
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
