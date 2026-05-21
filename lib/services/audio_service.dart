import 'dart:io';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import '../core/utils/file_utils.dart';

enum AudioRecordingState { idle, recording, stopped }
enum AudioPlaybackState { idle, playing, paused, stopped }

class AudioService {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  AudioRecordingState _recordingState = AudioRecordingState.idle;
  AudioPlaybackState _playbackState = AudioPlaybackState.idle;

  AudioRecordingState get recordingState => _recordingState;
  AudioPlaybackState get playbackState => _playbackState;

  String? _currentRecordingPath;

  Stream<Duration> get positionStream => _player.onPositionChanged;
  Stream<PlayerState> get playerStateStream => _player.onPlayerStateChanged;

  /// Starts recording audio to a temp file.
  Future<bool> startRecording() async {
    if (_recordingState == AudioRecordingState.recording) return false;

    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) return false;

    final dir = await getTemporaryDirectory();
    _currentRecordingPath = '${dir.path}/lifi_rec_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        sampleRate: 16000,
        bitRate: 64000,
        numChannels: 1,
      ),
      path: _currentRecordingPath!,
    );

    _recordingState = AudioRecordingState.recording;
    return true;
  }

  /// Stops recording and returns the recorded bytes.
  Future<List<int>?> stopRecording() async {
    if (_recordingState != AudioRecordingState.recording) return null;

    await _recorder.stop();
    _recordingState = AudioRecordingState.stopped;

    if (_currentRecordingPath == null) return null;
    final file = File(_currentRecordingPath!);
    if (!await file.exists()) return null;

    final bytes = await file.readAsBytes();
    return bytes.toList();
  }

  /// Cancels an in-progress recording without saving.
  Future<void> cancelRecording() async {
    if (_recordingState == AudioRecordingState.recording) {
      await _recorder.cancel();
      _recordingState = AudioRecordingState.idle;
    }
  }

  /// Plays audio from [bytes] (saves to temp file first).
  Future<void> playFromBytes(List<int> bytes) async {
    final path = await FileUtils.saveAudio(bytes);
    await playFromPath(path);
  }

  /// Plays audio from a file [path].
  Future<void> playFromPath(String path) async {
    await _player.stop();
    await _player.play(DeviceFileSource(path));
    _playbackState = AudioPlaybackState.playing;
  }

  Future<void> pausePlayback() async {
    await _player.pause();
    _playbackState = AudioPlaybackState.paused;
  }

  Future<void> resumePlayback() async {
    await _player.resume();
    _playbackState = AudioPlaybackState.playing;
  }

  Future<void> stopPlayback() async {
    await _player.stop();
    _playbackState = AudioPlaybackState.stopped;
  }

  Future<void> dispose() async {
    await _recorder.dispose();
    await _player.dispose();
  }
}
