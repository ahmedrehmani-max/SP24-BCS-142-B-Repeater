import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../game/entities.dart';
import '../game/game_world.dart';
import '../game/level_builder.dart';
import '../services/audio_service.dart';
import 'storage.dart';

/// Wraps [GameWorld] for the UI: drives the clock, plays the sounds the
/// world asks for, and saves progress when a run ends.
class GameController extends ChangeNotifier {
  final _storage = Storage.instance;
  final _audio = AudioService.instance;

  late GameWorld world;

  bool paused = false;
  bool get running => !paused && !isOver && !isLevelComplete;

  bool get isOver => world.phase == WorldPhase.gameOver;
  bool get isLevelComplete => world.phase == WorldPhase.levelComplete;
  bool get canAim => world.phase == WorldPhase.aiming && !paused;

  /// Where the player is currently dragging, for the aim preview.
  Offset? aimTarget;

  int bestScore = 0;
  bool newRecord = false;
  int bricksBrokenThisRun = 0;

  /// Set up a run. [level] is ignored in endless mode.
  Future<void> startGame({required bool endless, int level = 1}) async {
    world = GameWorld(endless: endless)..level = level;
    world.start();

    paused = false;
    aimTarget = null;
    newRecord = false;
    bricksBrokenThisRun = 0;

    bestScore = endless
        ? await _storage.endlessBest()
        : await _storage.levelScore(level);

    await _storage.addGamePlayed();
    await _audio.startMusic();
    notifyListeners();
  }

  /// One frame.
  void tick(double dt) {
    if (!running) return;
    // A long frame (app resumed, slow device) must not teleport the balls.
    world.update(dt.clamp(0.0, 0.05));
    _drainEvents();
    notifyListeners();
  }

  void _drainEvents() {
    if (world.events.isEmpty) return;

    for (final event in world.events) {
      switch (event) {
        case GameEvent.bounce:
          _audio.play(Sfx.bounce);
        case GameEvent.brickHit:
          _audio.play(Sfx.brick);
        case GameEvent.brickBroken:
          bricksBrokenThisRun++;
          _audio.play(Sfx.breakBrick);
          _audio.buzz();
        case GameEvent.powerUp:
          _audio.play(Sfx.powerUp);
          _audio.buzz();
        case GameEvent.levelUp:
          _audio.play(Sfx.levelUp);
          _audio.buzz(strong: true);
          _finishRun(levelCleared: true);
        case GameEvent.gameOver:
          _audio.play(Sfx.gameOver);
          _audio.buzz(strong: true);
          _finishRun(levelCleared: false);
      }
    }
    world.events.clear();
  }

  // ------------------------------------------------------------- input

  void updateAim(Offset target) {
    if (!canAim) return;
    aimTarget = target;
    notifyListeners();
  }

  void releaseAim() {
    if (!canAim || aimTarget == null) return;
    final target = aimTarget!;
    aimTarget = null;
    world.fire(target);
    _audio.play(Sfx.shoot);
    notifyListeners();
  }

  void cancelAim() {
    aimTarget = null;
    notifyListeners();
  }

  // ------------------------------------------------------------ controls

  void togglePause() {
    paused = !paused;
    _audio.play(Sfx.click);
    notifyListeners();
  }

  void resume() {
    paused = false;
    _audio.play(Sfx.click);
    notifyListeners();
  }

  Future<void> restart() async {
    _audio.play(Sfx.click);
    await startGame(endless: world.endless, level: world.level);
  }

  Future<void> advanceLevel() async {
    _audio.play(Sfx.click);
    if (world.level >= LevelBuilder.totalLevels) {
      await startGame(endless: false, level: world.level);
      return;
    }
    final next = world.level + 1;
    final carriedScore = world.score;
    await startGame(endless: false, level: next);
    world.score = carriedScore;
    notifyListeners();
  }

  // ------------------------------------------------------------- saving

  Future<void> _finishRun({required bool levelCleared}) async {
    await _storage.addBricksBroken(bricksBrokenThisRun);

    if (world.endless) {
      newRecord = await _storage.recordEndless(world.score, world.rowsSpawned);
      if (newRecord) bestScore = world.score;
      return;
    }

    final previous = await _storage.levelScore(world.level);
    newRecord = world.score > previous;
    await _storage.recordLevelScore(world.level, world.score);
    if (newRecord) bestScore = world.score;

    if (levelCleared) await _storage.unlock(world.level + 1);
  }

  /// Aim direction currently chosen, for the preview line.
  Offset? get aimDirection =>
      aimTarget == null ? null : world.aimFrom(aimTarget!);

  /// Where the preview line would travel, bouncing off the side walls.
  List<Offset> previewPath({int maxPoints = 28}) {
    final direction = aimDirection;
    if (direction == null) return const [];

    final points = <Offset>[world.launcher];
    var position = world.launcher;
    var velocity = direction;

    for (var i = 0; i < maxPoints; i++) {
      position += velocity * 0.22;

      if (position.dx - ballRadius < 0) {
        position = Offset(ballRadius, position.dy);
        velocity = Offset(velocity.dx.abs(), velocity.dy);
      } else if (position.dx + ballRadius > fieldColumns) {
        position = Offset(fieldColumns - ballRadius, position.dy);
        velocity = Offset(-velocity.dx.abs(), velocity.dy);
      }

      // Stop the guide at the first brick or at the ceiling, so it hints at
      // the shot without solving the puzzle for the player.
      if (position.dy - ballRadius < 0) break;
      if (world.bricks.any((b) => b.rect.inflate(ballRadius).contains(position))) {
        break;
      }
      points.add(position);
    }
    return points;
  }
}
