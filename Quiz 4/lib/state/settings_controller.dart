import 'package:flutter/foundation.dart';

import '../services/audio_service.dart';
import 'storage.dart';

/// Music / sound / vibration switches, persisted and applied immediately.
class SettingsController extends ChangeNotifier {
  final _storage = Storage.instance;
  final _audio = AudioService.instance;

  bool musicOn = true;
  bool soundOn = true;
  bool vibrationOn = true;

  Future<void> load() async {
    musicOn = await _storage.musicOn();
    soundOn = await _storage.soundOn();
    vibrationOn = await _storage.vibrationOn();

    _audio.musicOn = musicOn;
    _audio.soundOn = soundOn;
    _audio.vibrationOn = vibrationOn;
    notifyListeners();
  }

  Future<void> setMusic(bool value) async {
    musicOn = value;
    notifyListeners();
    await _storage.setMusic(value);
    await _audio.setMusicEnabled(value);
  }

  Future<void> setSound(bool value) async {
    soundOn = value;
    _audio.soundOn = value;
    notifyListeners();
    await _storage.setSound(value);
  }

  Future<void> setVibration(bool value) async {
    vibrationOn = value;
    _audio.vibrationOn = value;
    notifyListeners();
    await _storage.setVibration(value);
  }
}
