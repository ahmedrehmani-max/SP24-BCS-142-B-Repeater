import 'dart:math';
import 'dart:ui';

import 'entities.dart';
import 'level_builder.dart';

/// What the world is doing right now.
enum WorldPhase { aiming, firing, advancing, levelComplete, gameOver }

/// Something that happened during a step, so the screen can play a sound or
/// show a popup without the engine knowing about Flutter.
enum GameEvent { bounce, brickHit, brickBroken, powerUp, levelUp, gameOver }

/// The rules and physics of one playthrough.
///
/// Pure Dart with no Flutter dependency beyond `Offset`, so every rule here
/// is unit tested directly.
class GameWorld {
  final bool endless;
  final Random _random;

  GameWorld({required this.endless, int? seed})
      : _random = Random(seed ?? DateTime.now().millisecondsSinceEpoch);

  final List<Brick> bricks = [];
  final List<PowerUp> powerUps = [];
  final List<Ball> balls = [];

  /// Events raised during the last [update]; the screen drains these.
  final List<GameEvent> events = [];

  WorldPhase phase = WorldPhase.aiming;

  int level = 1;
  int score = 0;
  int turn = 0;

  /// Balls owned by the player, and the extra ones granted for this turn only.
  ///
  /// Starting at three rather than one: a level only lasts about eight turns
  /// before the bricks reach the line, which is not enough to clear a board
  /// with a single ball.
  int ballCount = startingBalls;
  int bonusBalls = 0;

  int get volleySize => ballCount + bonusBalls;

  /// Where the next volley is fired from.
  double launcherX = fieldColumns / 2;
  double get launcherY => fieldHeight - 0.4;
  Offset get launcher => Offset(launcherX, launcherY);

  double get floorY => fieldHeight - 0.25;

  // Firing state.
  Offset _aimDirection = const Offset(0, -1);
  int _ballsToLaunch = 0;
  double _launchTimer = 0;
  double? _nextLauncherX;

  /// Rows pushed down so far — drives the difficulty ramp in endless mode.
  int rowsSpawned = 0;

  static const _launchInterval = 0.07;
  static const startingBalls = 3;

  void start() {
    bricks.clear();
    powerUps.clear();
    balls.clear();
    events.clear();
    score = 0;
    turn = 0;
    ballCount = startingBalls;
    bonusBalls = 0;
    rowsSpawned = 0;
    launcherX = fieldColumns / 2;
    phase = WorldPhase.aiming;
    LevelBuilder.populate(this, level);
  }

  // ------------------------------------------------------------------ aim

  /// Normalised aim direction, clamped so the player cannot shoot sideways or
  /// downwards and stall the turn forever.
  Offset aimFrom(Offset target) {
    var direction = target - launcher;
    if (direction.distance < 0.001) return const Offset(0, -1);
    direction = direction / direction.distance;

    const minimumRise = 0.12;
    if (direction.dy > -minimumRise) {
      final dx = direction.dx >= 0 ? 1.0 : -1.0;
      final horizontal = sqrt(1 - minimumRise * minimumRise);
      direction = Offset(dx * horizontal, -minimumRise);
    }
    return direction;
  }

  /// Begins a volley in the direction of [target].
  void fire(Offset target) {
    if (phase != WorldPhase.aiming) return;
    _aimDirection = aimFrom(target);
    _ballsToLaunch = volleySize;
    _launchTimer = 0;
    _nextLauncherX = null;
    turn++;
    phase = WorldPhase.firing;
  }

  // ----------------------------------------------------------------- step

  /// Advances the simulation by [dt] seconds.
  void update(double dt) {
    if (phase != WorldPhase.firing) return;

    _releaseQueuedBalls(dt);

    // Long frames are split so a fast ball cannot pass straight through a
    // brick between two positions.
    final steps = max(1, (ballSpeed * dt / 0.08).ceil());
    final stepDt = dt / steps;
    for (var i = 0; i < steps; i++) {
      for (final ball in balls) {
        if (ball.active) _moveBall(ball, stepDt);
      }
    }

    bricks.removeWhere((brick) => brick.destroyed);

    if (_ballsToLaunch == 0 && balls.every((b) => !b.active)) {
      _endTurn();
    }
  }

  void _releaseQueuedBalls(double dt) {
    if (_ballsToLaunch <= 0) return;
    _launchTimer -= dt;
    while (_ballsToLaunch > 0 && _launchTimer <= 0) {
      balls.add(Ball(
        position: launcher,
        velocity: _aimDirection * ballSpeed,
      ));
      _ballsToLaunch--;
      _launchTimer += _launchInterval;
    }
  }

  void _moveBall(Ball ball, double dt) {
    ball.position += ball.velocity * dt;

    _bounceOffWalls(ball);
    _collectPowerUps(ball);
    _hitBricks(ball);

    if (ball.position.dy >= floorY) {
      ball.active = false;
      // The next volley starts where the first ball came down.
      _nextLauncherX ??= ball.position.dx.clamp(0.35, fieldColumns - 0.35);
    }
  }

  void _bounceOffWalls(Ball ball) {
    var (x, y) = (ball.position.dx, ball.position.dy);
    var velocity = ball.velocity;

    if (x - ballRadius < 0) {
      x = ballRadius;
      velocity = Offset(velocity.dx.abs(), velocity.dy);
      events.add(GameEvent.bounce);
    } else if (x + ballRadius > fieldColumns) {
      x = fieldColumns - ballRadius;
      velocity = Offset(-velocity.dx.abs(), velocity.dy);
      events.add(GameEvent.bounce);
    }

    if (y - ballRadius < 0) {
      y = ballRadius;
      velocity = Offset(velocity.dx, velocity.dy.abs());
      events.add(GameEvent.bounce);
    }

    ball.position = Offset(x, y);
    ball.velocity = velocity;
  }

  void _collectPowerUps(Ball ball) {
    for (final powerUp in powerUps) {
      if (powerUp.collected) continue;
      if ((ball.position - powerUp.center).distance >
          powerUp.radius + ballRadius) {
        continue;
      }

      powerUp.collected = true;
      events.add(GameEvent.powerUp);
      switch (powerUp.kind) {
        case PowerUpKind.extraBall:
          ballCount++;
        case PowerUpKind.multiBall:
          bonusBalls += ballCount;
        case PowerUpKind.bomb:
          _clearRow(powerUp.row);
      }
    }
    powerUps.removeWhere((p) => p.collected);
  }

  void _hitBricks(Ball ball) {
    for (final brick in bricks) {
      if (brick.destroyed) continue;
      final rect = brick.rect;

      // Closest point on the brick to the ball's centre.
      final closest = Offset(
        ball.position.dx.clamp(rect.left, rect.right),
        ball.position.dy.clamp(rect.top, rect.bottom),
      );
      final offset = ball.position - closest;
      if (offset.distance > ballRadius) continue;

      // Steel only takes one hit per ball per volley.
      if (brick.kind == BrickKind.steel && !ball.struck.add(brick)) continue;

      _damage(brick);
      _reflect(ball, rect, closest, offset);
      return; // One brick per step keeps the bounce predictable.
    }
  }

  /// Pushes the ball out of the brick and flips the velocity on whichever
  /// axis it entered from.
  void _reflect(Ball ball, Rect rect, Offset closest, Offset offset) {
    if (offset.distance > 0.0001) {
      // Hit a face or a corner: separate along the shallower overlap.
      final push = offset / offset.distance * (ballRadius - offset.distance);
      ball.position += push;

      if (offset.dx.abs() > offset.dy.abs()) {
        ball.velocity = Offset(
          offset.dx.isNegative
              ? -ball.velocity.dx.abs()
              : ball.velocity.dx.abs(),
          ball.velocity.dy,
        );
      } else {
        ball.velocity = Offset(
          ball.velocity.dx,
          offset.dy.isNegative
              ? -ball.velocity.dy.abs()
              : ball.velocity.dy.abs(),
        );
      }
      return;
    }

    // Centre is inside the brick: leave by the nearest edge.
    final toLeft = (ball.position.dx - rect.left).abs();
    final toRight = (rect.right - ball.position.dx).abs();
    final toTop = (ball.position.dy - rect.top).abs();
    final toBottom = (rect.bottom - ball.position.dy).abs();
    final smallest = [toLeft, toRight, toTop, toBottom].reduce(min);

    if (smallest == toLeft) {
      ball.position = Offset(rect.left - ballRadius, ball.position.dy);
      ball.velocity = Offset(-ball.velocity.dx.abs(), ball.velocity.dy);
    } else if (smallest == toRight) {
      ball.position = Offset(rect.right + ballRadius, ball.position.dy);
      ball.velocity = Offset(ball.velocity.dx.abs(), ball.velocity.dy);
    } else if (smallest == toTop) {
      ball.position = Offset(ball.position.dx, rect.top - ballRadius);
      ball.velocity = Offset(ball.velocity.dx, -ball.velocity.dy.abs());
    } else {
      ball.position = Offset(ball.position.dx, rect.bottom + ballRadius);
      ball.velocity = Offset(ball.velocity.dx, ball.velocity.dy.abs());
    }
  }

  void _damage(Brick brick) {
    brick.hits--;
    score += 1;
    events.add(GameEvent.brickHit);

    if (!brick.destroyed) return;

    score += 10 * level;
    events.add(GameEvent.brickBroken);
    if (brick.kind == BrickKind.explosive) _explode(brick);
  }

  /// An explosive brick takes its neighbours with it.
  void _explode(Brick source) {
    for (final brick in bricks) {
      if (identical(brick, source) || brick.destroyed) continue;
      final sameArea = (brick.column - source.column).abs() <= 1 &&
          (brick.row - source.row).abs() <= 1.01;
      if (!sameArea) continue;
      brick.hits = 0;
      score += 10 * level;
      events.add(GameEvent.brickBroken);
    }
  }

  void _clearRow(double row) {
    for (final brick in bricks) {
      if ((brick.row - row).abs() < 0.01 && !brick.destroyed) {
        brick.hits = 0;
        score += 10 * level;
        events.add(GameEvent.brickBroken);
      }
    }
    bricks.removeWhere((brick) => brick.destroyed);
  }

  // ------------------------------------------------------------- turn end

  void _endTurn() {
    balls.clear();
    bonusBalls = 0;
    if (_nextLauncherX != null) launcherX = _nextLauncherX!;

    // Levels end when the board is clear; endless mode never does.
    if (!endless && bricks.isEmpty) {
      score += 100 * level;
      phase = WorldPhase.levelComplete;
      events.add(GameEvent.levelUp);
      return;
    }

    _advanceRows();
  }

  /// Everything shifts down one row and a fresh row appears at the top.
  void _advanceRows() {
    phase = WorldPhase.advancing;

    for (final brick in bricks) {
      brick.row += 1;
    }
    for (final powerUp in powerUps) {
      powerUp.row += 1;
    }

    // Endless keeps feeding rows forever; a level stops after its quota so
    // the board can actually be cleared.
    if (endless || rowsSpawned < LevelBuilder.extraRows(level)) {
      rowsSpawned++;
      LevelBuilder.spawnRow(this);
    }

    if (bricks.any((brick) => brick.row + 1 >= dangerRow)) {
      phase = WorldPhase.gameOver;
      events.add(GameEvent.gameOver);
      return;
    }

    if (!endless && bricks.isEmpty) {
      score += 100 * level;
      phase = WorldPhase.levelComplete;
      events.add(GameEvent.levelUp);
      return;
    }

    phase = WorldPhase.aiming;
  }

  /// Moves on to the next level, keeping the score and the balls earned.
  void nextLevel() {
    level++;
    bricks.clear();
    powerUps.clear();
    balls.clear();
    turn = 0;
    rowsSpawned = 0;
    launcherX = fieldColumns / 2;
    phase = WorldPhase.aiming;
    LevelBuilder.populate(this, level);
  }

  Random get random => _random;
}
