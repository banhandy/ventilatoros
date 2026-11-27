import 'package:audioplayers/audioplayers.dart';

/// Cross-platform sound playback service for ventilator cycle and alarm tones.
class SoundService {
  final bool enabled;
  AudioPlayer? _cyclePlayer;
  AudioPlayer? _alarmPlayer;

  SoundService({this.enabled = true});

  AudioPlayer _getOrCreateCyclePlayer() {
    final existing = _cyclePlayer;
    if (existing != null) return existing;
    final player = AudioPlayer()..audioCache = AudioCache(prefix: '');
    _cyclePlayer = player;
    return player;
  }

  AudioPlayer _getOrCreateAlarmPlayer() {
    final existing = _alarmPlayer;
    if (existing != null) return existing;
    final player = AudioPlayer()..audioCache = AudioCache(prefix: '');
    _alarmPlayer = player;
    return player;
  }

  /// Plays a brief cycle beep (end-of-breath indicator).
  Future<void> playCycleBeep() async {
    if (!enabled) return;
    try {
      await _getOrCreateCyclePlayer().play(AssetSource('media/beep-02.wav'));
    } catch (_) {
      // Ignore audio errors on headless tests or restricted web autoplay contexts.
    }
  }

  /// Plays the alarm alert tone.
  Future<void> playAlarmBeep() async {
    if (!enabled) return;
    try {
      await _getOrCreateAlarmPlayer().play(AssetSource('media/beep-09.wav'));
    } catch (_) {
      // Ignore audio errors on headless tests or restricted web autoplay contexts.
    }
  }

  Future<void> dispose() async {
    try {
      await _cyclePlayer?.dispose();
      await _alarmPlayer?.dispose();
    } catch (_) {
      // Ignore cleanup errors if player was never initialized natively.
    } finally {
      _cyclePlayer = null;
      _alarmPlayer = null;
    }
  }
}
