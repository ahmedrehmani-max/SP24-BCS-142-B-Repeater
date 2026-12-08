import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';

/// Sound effects, matching the files in assets/audio.
enum Sfx { shoot, bounce, brick, breakBrick, powerUp, levelUp, gameOver, click }

/// Background music and sound effects.
///
/// Every call is guarded: on a device without working audio the game must
/// keep playing rather than throw.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final _music = AudioPlayer();
  // Bounces come in bursts, so effects rotate over a few players instead of
  // cutting each other off.
  final _effects = List.generate(4, (_) => AudioPlayer());
  int _next = 0;

  bool musicOn = true;
  bool soundOn = true;
  bool vibrationOn = true;

  bool _musicPlaying = false;
  bool? _hasVibrator;

  /// Bounces are frequent; this keeps them from becoming a drone.
  DateTime _lastBounce = DateTime.fromMillisecondsSinceEpoch(0);

  static const _files = <Sfx, String>{
    Sfx.shoot: 'audio/shoot.wav',
    Sfx.bounce: 'audio/bounce.wav',
    Sfx.brick: 'audio/brick.wav',
    Sfx.breakBrick: 'audio/break.wav',
    Sfx.powerUp: 'audio/powerup.wav',
    Sfx.levelUp: 'audio/levelup.wav',
    Sfx.gameOver: 'audio/gameover.wav',
    Sfx.click: 'audio/click.wav',
  };

  Future<void> init() async {
    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.30);
      for (final player in _effects) {
        await player.setVolume(0.85);
        await player.setReleaseMode(ReleaseMode.stop);
      }
    } catch (error) {
      debugPrint('Audio unavailable: $error');
    }
  }

  Future<void> startMusic() async {
    if (!musicOn || _musicPlaying) return;
    try {
      await _music.play(AssetSource('audio/music.wav'));
      _musicPlaying = true;
    } catch (error) {
      debugPrint('Music could not start: $error');
    }
  }

  Future<void> stopMusic() async {
    try {
      await _music.stop();
    } catch (error) {
      debugPrint('Music could not stop: $error');
    }
    _musicPlaying = false;
  }

  Future<void> setMusicEnabled(bool value) async {
    musicOn = value;
    if (value) {
      await startMusic();
    } else {
      await stopMusic();
    }
  }

  Future<void> play(Sfx effect) async {
    if (!soundOn) return;

    if (effect == Sfx.bounce) {
      final now = DateTime.now();
      if (now.difference(_lastBounce).inMilliseconds < 55) return;
      _lastBounce = now;
    }

    try {
      final player = _effects[_next];
      _next = (_next + 1) % _effects.length;
      await player.stop();
      await player.play(AssetSource(_files[effect]!));
    } catch (error) {
      debugPrint('Sound effect failed: $error');
    }
  }

  /// Short haptic tick. [strong] is used for breaks and game over.
  Future<void> buzz({bool strong = false}) async {
    if (!vibrationOn) return;
    try {
      _hasVibrator ??= await Vibration.hasVibrator();
      if (_hasVibrator != true) return;
      await Vibration.vibrate(duration: strong ? 110 : 20);
    } catch (error) {
      debugPrint('Vibration unavailable: $error');
    }
  }

  Future<void> dispose() async {
    await _music.dispose();
    for (final player in _effects) {
      await player.dispose();
    }
  }
}
