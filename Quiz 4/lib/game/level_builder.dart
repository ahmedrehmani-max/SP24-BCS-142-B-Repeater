import 'dart:math';

import 'entities.dart';
import 'game_world.dart';

/// Builds the starting board for a level and the rows that keep coming.
class LevelBuilder {
  static const totalLevels = 15;

  /// Extra rows a level pushes in before it stops.
  ///
  /// A level has to be finishable: once these have arrived, no more bricks
  /// appear and the player can clear the board. Endless mode ignores this.
  static int extraRows(int level) => 2 + level;

  /// Rows laid out when a level opens. Endless mode starts almost empty and
  /// builds up from the rows pushed in each turn.
  /// Kept small: the bottom row only has about eight turns before it
  /// reaches the danger line, so a level has to be clearable in that time.
  static int startingRows(int level) {
    if (level <= 2) return 2;
    if (level <= 5) return 3;
    if (level <= 9) return 4;
    return 5;
  }

  /// Typical hit count for a brick at this point in the game.
  static int baseStrength(GameWorld world) {
    final progress = world.endless
        ? world.rowsSpawned
        : (world.level - 1) * 3 + world.rowsSpawned;
    return 1 + progress ~/ 3;
  }

  /// How full a row is, as a fraction of the columns.
  static double density(int level) => (0.45 + level * 0.025).clamp(0.45, 0.75);

  /// Patterns that make the boards look designed rather than random.
  static bool _inPattern(int level, int column, int row) {
    switch (level % 5) {
      case 0: // checkerboard
        return (column + row) % 2 == 0;
      case 1: // solid
        return true;
      case 2: // pyramid
        final middle = (fieldColumns - 1) / 2;
        return (column - middle).abs() <= row;
      case 3: // edges only
        return column == 0 || column == fieldColumns - 1 || row % 2 == 0;
      default: // centre block
        return column > 0 && column < fieldColumns - 1;
    }
  }

  static void populate(GameWorld world, int level) {
    final rows = world.endless ? 2 : startingRows(level);
    for (var row = 0; row < rows; row++) {
      _buildRow(world, row.toDouble(), level);
    }
    // Always give the player something to collect on the opening board.
    if (world.powerUps.isEmpty) {
      world.powerUps.add(PowerUp(
        column: world.random.nextInt(fieldColumns),
        row: (rows - 1).toDouble(),
        kind: PowerUpKind.extraBall,
      ));
    }
  }

  /// The new row that appears at the top after every turn.
  static void spawnRow(GameWorld world) =>
      _buildRow(world, 0, world.level, isNewRow: true);

  static void _buildRow(
    GameWorld world,
    double row,
    int level, {
    bool isNewRow = false,
  }) {
    final random = world.random;
    final strength = baseStrength(world);
    final fill = density(level);

    final occupied = <int>[];
    for (var column = 0; column < fieldColumns; column++) {
      if (!isNewRow && !_inPattern(level, column, row.toInt())) continue;
      if (random.nextDouble() > fill) continue;

      occupied.add(column);
      world.bricks.add(Brick(
        column: column,
        row: row,
        hits: _strengthFor(random, strength),
        kind: _kindFor(random, level),
      ));
    }

    // A row with no gaps is unplayable, so force one.
    if (occupied.length == fieldColumns) {
      final gap = random.nextInt(fieldColumns);
      world.bricks.removeWhere(
        (brick) => brick.column == gap && (brick.row - row).abs() < 0.01,
      );
      occupied.remove(gap);
    }

    _maybeAddPowerUp(world, row, occupied, random);
  }

  static int _strengthFor(Random random, int base) {
    final roll = random.nextDouble();
    if (roll < 0.15) return max(1, (base * 2.2).round()); // tough one
    if (roll < 0.35) return max(1, (base * 1.5).round());
    return max(1, base);
  }

  static BrickKind _kindFor(Random random, int level) {
    final roll = random.nextDouble();
    if (level >= 3 && roll < 0.08) return BrickKind.explosive;
    if (level >= 5 && roll < 0.18) return BrickKind.steel;
    return BrickKind.normal;
  }

  /// Drops a collectible into one of the row's empty cells.
  static void _maybeAddPowerUp(
    GameWorld world,
    double row,
    List<int> occupied,
    Random random,
  ) {
    final free = [
      for (var column = 0; column < fieldColumns; column++)
        if (!occupied.contains(column)) column,
    ];
    if (free.isEmpty) return;

    final roll = random.nextDouble();
    final PowerUpKind kind;
    if (roll < 0.45) {
      kind = PowerUpKind.extraBall;
    } else if (roll < 0.58) {
      kind = PowerUpKind.multiBall;
    } else if (roll < 0.66) {
      kind = PowerUpKind.bomb;
    } else {
      return;
    }

    world.powerUps.add(PowerUp(
      column: free[random.nextInt(free.length)],
      row: row,
      kind: kind,
    ));
  }
}
