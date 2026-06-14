import 'package:audioplayers/audioplayers.dart';

// Singleton sound service. Falls back silently if an asset is missing or empty.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final AudioPlayer _player = AudioPlayer();
  bool _enabled = true;

  bool get enabled => _enabled;
  void toggle() => _enabled = !_enabled;

  Future<void> playCorrect()   => _play('sounds/correct.mp3');
  Future<void> playWrong()     => _play('sounds/wrong.mp3');
  Future<void> playTick()      => _play('sounds/tick.mp3');
  Future<void> playPowerCard() => _play('sounds/powercard.mp3');
  Future<void> playFanfare()   => _play('sounds/fanfare.mp3');

  Future<void> _play(String asset) async {
    if (!_enabled) return;
    try {
      await _player.play(AssetSource(asset));
    } catch (_) {
      // Asset stub is empty or missing — ignore gracefully
    }
  }

  void dispose() => _player.dispose();
}
