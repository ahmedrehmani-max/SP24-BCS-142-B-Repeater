import 'package:shared_preferences/shared_preferences.dart';

/// Everything the game remembers between runs.
class Storage {
  Storage._();
  static final Storage instance = Storage._();

  static const _kUnlocked = 'unlocked_level';
  static const _kLevelScore = 'level_score_';
  static const _kEndlessBest = 'endless_best';
  static const _kEndlessRows = 'endless_best_rows';
  static const _kTotalBricks = 'total_bricks_broken';
  static const _kGamesPlayed = 'games_played';
  static const _kMusic = 'music_on';
  static const _kSound = 'sound_on';
  static const _kVibration = 'vibration_on';

  SharedPreferences? _prefs;
  Future<SharedPreferences> get _store async =>
      _prefs ??= await SharedPreferences.getInstance();

  // -------------------------------------------------------- progression

  Future<int> unlockedLevel() async => (await _store).getInt(_kUnlocked) ?? 1;

  Future<void> unlock(int level) async {
    final store = await _store;
    if (level > (store.getInt(_kUnlocked) ?? 1)) {
      await store.setInt(_kUnlocked, level);
    }
  }

  Future<int> levelScore(int level) async =>
      (await _store).getInt('$_kLevelScore$level') ?? 0;

  /// Scores only ever go up, so replaying cannot lose a best.
  Future<void> recordLevelScore(int level, int score) async {
    final store = await _store;
    final key = '$_kLevelScore$level';
    if (score > (store.getInt(key) ?? 0)) await store.setInt(key, score);
  }

  Future<Map<int, int>> allLevelScores(int totalLevels) async {
    final store = await _store;
    return {
      for (var level = 1; level <= totalLevels; level++)
        level: store.getInt('$_kLevelScore$level') ?? 0,
    };
  }

  Future<int> endlessBest() async => (await _store).getInt(_kEndlessBest) ?? 0;
  Future<int> endlessBestRows() async =>
      (await _store).getInt(_kEndlessRows) ?? 0;

  Future<bool> recordEndless(int score, int rows) async {
    final store = await _store;
    final isRecord = score > (store.getInt(_kEndlessBest) ?? 0);
    if (isRecord) {
      await store.setInt(_kEndlessBest, score);
      await store.setInt(_kEndlessRows, rows);
    }
    return isRecord;
  }

  // ----------------------------------------------------------- lifetime

  Future<int> totalBricksBroken() async =>
      (await _store).getInt(_kTotalBricks) ?? 0;

  Future<void> addBricksBroken(int count) async {
    final store = await _store;
    await store.setInt(_kTotalBricks, (store.getInt(_kTotalBricks) ?? 0) + count);
  }

  Future<int> gamesPlayed() async => (await _store).getInt(_kGamesPlayed) ?? 0;

  Future<void> addGamePlayed() async {
    final store = await _store;
    await store.setInt(_kGamesPlayed, (store.getInt(_kGamesPlayed) ?? 0) + 1);
  }

  Future<void> resetProgress(int totalLevels) async {
    final store = await _store;
    for (var level = 1; level <= totalLevels; level++) {
      await store.remove('$_kLevelScore$level');
    }
    await store.setInt(_kUnlocked, 1);
    await store.remove(_kEndlessBest);
    await store.remove(_kEndlessRows);
    await store.remove(_kTotalBricks);
    await store.remove(_kGamesPlayed);
  }

  // ----------------------------------------------------------- settings

  Future<bool> musicOn() async => (await _store).getBool(_kMusic) ?? true;
  Future<bool> soundOn() async => (await _store).getBool(_kSound) ?? true;
  Future<bool> vibrationOn() async =>
      (await _store).getBool(_kVibration) ?? true;

  Future<void> setMusic(bool v) async => (await _store).setBool(_kMusic, v);
  Future<void> setSound(bool v) async => (await _store).setBool(_kSound, v);
  Future<void> setVibration(bool v) async =>
      (await _store).setBool(_kVibration, v);
}
