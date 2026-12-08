// Tests for the game rules, physics and level generation.

import 'package:flutter_test/flutter_test.dart';

import 'package:brick_breaker/game/entities.dart';
import 'package:brick_breaker/game/game_world.dart';
import 'package:brick_breaker/game/level_builder.dart';

/// A world with a known board, so the physics tests are deterministic.
GameWorld emptyWorld({bool endless = false}) {
  final world = GameWorld(endless: endless, seed: 42);
  world.start();
  world.bricks.clear();
  world.powerUps.clear();
  world.phase = WorldPhase.aiming;
  return world;
}

/// Runs the simulation until the turn ends, or gives up.
void runTurn(GameWorld world, {double seconds = 30}) {
  const dt = 1 / 120;
  for (var t = 0.0; t < seconds; t += dt) {
    if (world.phase != WorldPhase.firing) return;
    world.update(dt);
  }
}

void main() {
  group('aiming', () {
    test('the aim direction is normalised', () {
      final world = emptyWorld();
      final direction = world.aimFrom(const Offset(3, 0));
      expect(direction.distance, closeTo(1.0, 0.0001));
    });

    test('shooting downwards is clamped to a shallow upward angle', () {
      final world = emptyWorld();
      // Target below the launcher.
      final direction = world.aimFrom(Offset(world.launcherX, fieldHeight));
      expect(direction.dy, lessThan(0), reason: 'must still travel upward');
    });

    test('a sideways shot keeps its horizontal direction', () {
      final world = emptyWorld();
      final right = world.aimFrom(Offset(fieldColumns.toDouble(), fieldHeight));
      final left = world.aimFrom(Offset(0, fieldHeight));
      expect(right.dx, greaterThan(0));
      expect(left.dx, lessThan(0));
    });
  });

  group('walls', () {
    test('a ball bounces off the side walls instead of leaving the field', () {
      final world = emptyWorld();
      world.fire(Offset(fieldColumns.toDouble(), 0)); // up and to the right

      const dt = 1 / 120;
      for (var i = 0; i < 400; i++) {
        world.update(dt);
        for (final ball in world.balls) {
          expect(ball.position.dx, greaterThanOrEqualTo(-0.01));
          expect(ball.position.dx, lessThanOrEqualTo(fieldColumns + 0.01));
          expect(ball.position.dy, greaterThanOrEqualTo(-0.01));
        }
      }
    });

    test('a ball reaching the floor is returned and ends the turn', () {
      final world = emptyWorld();
      world.fire(Offset(world.launcherX, 0));
      runTurn(world);

      expect(world.phase, isNot(WorldPhase.firing));
      expect(world.balls, isEmpty);
    });
  });

  group('bricks', () {
    test('a hit reduces the count and a spent brick is removed', () {
      final world = emptyWorld();
      world.bricks.add(Brick(column: 3, row: 5, hits: 2, kind: BrickKind.normal));
      world.launcherX = 3.5;

      world.fire(const Offset(3.5, 0));
      runTurn(world);

      // A fresh row always spawns at the top after a turn, so look only at
      // the brick under test — it moved down one row.
      final remaining =
          world.bricks.where((b) => b.column == 3 && b.row == 6).toList();
      if (remaining.isNotEmpty) {
        expect(remaining.single.hits, lessThan(2), reason: 'it took damage');
      }
      expect(world.score, greaterThan(0), reason: 'hits always score');
    });

    test('breaking a brick scores and clears it', () {
      final world = emptyWorld();
      world.bricks.add(Brick(column: 3, row: 5, hits: 1, kind: BrickKind.normal));
      world.launcherX = 3.5;

      world.fire(const Offset(3.5, 0));
      runTurn(world);

      expect(world.bricks, isEmpty);
      expect(world.score, greaterThan(0));
    });

    test('an explosive brick takes its neighbours with it', () {
      final world = emptyWorld();
      world.bricks
        ..add(Brick(column: 3, row: 5, hits: 1, kind: BrickKind.explosive))
        ..add(Brick(column: 2, row: 5, hits: 9, kind: BrickKind.normal))
        ..add(Brick(column: 4, row: 5, hits: 9, kind: BrickKind.normal))
        // Far away, should survive.
        ..add(Brick(column: 0, row: 2, hits: 9, kind: BrickKind.normal));
      world.launcherX = 3.5;

      world.fire(const Offset(3.5, 0));
      runTurn(world);

      // Rows shift down by one, and a new row spawns at row 0; the three
      // bricks that were on row 5 should all be gone.
      expect(world.bricks.where((b) => b.row == 6), isEmpty);
      expect(
        world.bricks.any((b) => b.column == 0 && b.row == 3),
        isTrue,
        reason: 'a brick far from the blast survives',
      );
    });
  });

  group('power-ups', () {
    test('an extra ball is added to every future volley', () {
      final world = emptyWorld();
      world.powerUps
          .add(PowerUp(column: 3, row: 5, kind: PowerUpKind.extraBall));
      world.launcherX = 3.5;
      expect(world.volleySize, GameWorld.startingBalls);

      world.fire(const Offset(3.5, 0));
      runTurn(world);

      expect(world.ballCount, GameWorld.startingBalls + 1);
      expect(world.powerUps, isEmpty);
    });

    test('multi-ball only doubles the next volley', () {
      final world = emptyWorld();
      world.ballCount = 3;
      world.powerUps
          .add(PowerUp(column: 3, row: 5, kind: PowerUpKind.multiBall));
      world.launcherX = 3.5;

      world.fire(const Offset(3.5, 0));
      runTurn(world);

      // Collected mid-turn, then cleared when the turn ended.
      expect(world.ballCount, 3);
      expect(world.bonusBalls, 0);
    });

    test('a bomb clears the row it sits on', () {
      final world = emptyWorld();
      world.powerUps.add(PowerUp(column: 3, row: 5, kind: PowerUpKind.bomb));
      world.bricks
        ..add(Brick(column: 1, row: 5, hits: 99, kind: BrickKind.normal))
        ..add(Brick(column: 5, row: 5, hits: 99, kind: BrickKind.normal))
        ..add(Brick(column: 1, row: 2, hits: 99, kind: BrickKind.normal));
      world.launcherX = 3.5;

      world.fire(const Offset(3.5, 0));
      runTurn(world);

      // Row 5 is wiped; the brick that was on row 2 survives on row 3.
      expect(world.bricks.where((b) => b.row == 6), isEmpty);
      expect(
        world.bricks.any((b) => b.column == 1 && b.row == 3),
        isTrue,
        reason: 'other rows are untouched',
      );
    });
  });

  group('turn flow', () {
    test('bricks move down a row after each turn', () {
      final world = emptyWorld();
      world.bricks
          .add(Brick(column: 0, row: 2, hits: 99, kind: BrickKind.normal));

      world.fire(Offset(world.launcherX, 0));
      runTurn(world);

      expect(
        world.bricks.any((b) => b.column == 0 && b.row == 3),
        isTrue,
        reason: 'the brick that was on row 2 is now on row 3',
      );
    });

    test('a brick reaching the danger line ends the game', () {
      final world = emptyWorld();
      world.bricks.add(
        Brick(column: 0, row: dangerRow - 1, hits: 99, kind: BrickKind.normal),
      );

      world.fire(Offset(world.launcherX, 0));
      runTurn(world);

      expect(world.phase, WorldPhase.gameOver);
    });

    test('clearing the board completes a level outside endless mode', () {
      final world = emptyWorld();
      world.bricks
          .add(Brick(column: 3, row: 5, hits: 1, kind: BrickKind.normal));
      world.launcherX = 3.5;

      world.fire(const Offset(3.5, 0));
      runTurn(world);

      expect(world.phase, WorldPhase.levelComplete);
    });

    test('a level stops sending rows so it can be cleared', () {
      final world = emptyWorld();
      final quota = LevelBuilder.extraRows(world.level);

      // Shoot straight up repeatedly; rows should stop arriving at the quota.
      for (var i = 0; i < quota + 6; i++) {
        if (world.phase != WorldPhase.aiming) break;
        world.fire(Offset(world.launcherX, 0));
        runTurn(world);
      }

      expect(world.rowsSpawned, lessThanOrEqualTo(quota));
    });

    test('endless mode never completes, it keeps adding rows', () {
      final world = emptyWorld(endless: true);
      world.fire(Offset(world.launcherX, 0));
      runTurn(world);

      expect(world.phase, isNot(WorldPhase.levelComplete));
      expect(world.rowsSpawned, greaterThan(0));
    });

    test('the next turn launches from where the first ball landed', () {
      final world = emptyWorld();
      final start = world.launcherX;
      world.fire(const Offset(0, 0)); // up and to the left
      runTurn(world);

      expect(world.launcherX, isNot(closeTo(start, 0.001)));
      expect(world.launcherX, greaterThanOrEqualTo(0.3));
      expect(world.launcherX, lessThanOrEqualTo(fieldColumns - 0.3));
    });
  });

  group('level generation', () {
    test('every level produces a playable board', () {
      for (var level = 1; level <= LevelBuilder.totalLevels; level++) {
        final world = GameWorld(endless: false, seed: level)..level = level;
        world.start();

        expect(world.bricks, isNotEmpty, reason: 'level $level has bricks');
        expect(world.phase, WorldPhase.aiming);

        for (final brick in world.bricks) {
          expect(brick.hits, greaterThan(0));
          expect(brick.column, inInclusiveRange(0, fieldColumns - 1));
          expect(brick.row, lessThan(dangerRow));
        }
      }
    });

    test('no starting board is already lost', () {
      for (var level = 1; level <= LevelBuilder.totalLevels; level++) {
        final world = GameWorld(endless: false, seed: level * 3)..level = level;
        world.start();
        expect(
          world.bricks.every((b) => b.row + 1 < dangerRow),
          isTrue,
          reason: 'level $level starts above the danger line',
        );
      }
    });

    test('a row always has at least one gap to shoot through', () {
      for (var seed = 0; seed < 25; seed++) {
        final world = GameWorld(endless: true, seed: seed);
        world.start();
        for (var row = 0; row < 3; row++) {
          final inRow =
              world.bricks.where((b) => (b.row - row).abs() < 0.01).length;
          expect(inRow, lessThan(fieldColumns));
        }
      }
    });

    test('difficulty rises as rows accumulate', () {
      final world = GameWorld(endless: true, seed: 7)..start();
      final early = LevelBuilder.baseStrength(world);
      world.rowsSpawned = 30;
      expect(LevelBuilder.baseStrength(world), greaterThan(early));
    });
  });
}
