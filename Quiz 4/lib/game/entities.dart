import 'dart:ui';

/// The playfield is measured in grid units, not pixels: one brick is 1x1, the
/// field is [fieldColumns] wide. The painter scales it to whatever space the
/// widget has, which is what makes the layout work on any screen size.
const int fieldColumns = 7;
const double fieldHeight = 12.0;

/// Row that bricks must not pass. Reaching it ends the game.
const double dangerRow = 10.0;

const double ballRadius = 0.13;
const double ballSpeed = 9.0;

/// Gap between a brick's cell and the brick drawn inside it.
const double brickInset = 0.06;

/// What a brick is made of, which decides how it looks and behaves.
enum BrickKind {
  /// Ordinary numbered brick.
  normal,

  /// Takes damage from every ball in the volley at once when first struck.
  steel,

  /// Destroys its neighbours when it breaks.
  explosive,
}

/// A numbered brick. [hits] is how many more times it must be struck.
class Brick {
  int column;
  double row;
  int hits;
  final int maxHits;
  final BrickKind kind;

  Brick({
    required this.column,
    required this.row,
    required this.hits,
    required this.kind,
  }) : maxHits = hits;

  Rect get rect => Rect.fromLTWH(
        column + brickInset,
        row + brickInset,
        1 - brickInset * 2,
        1 - brickInset * 2,
      );

  bool get destroyed => hits <= 0;

  /// 0 at full health, 1 when about to break — drives the colour ramp.
  double get damage => maxHits <= 0 ? 1 : 1 - (hits / maxHits);
}

/// What a collectible gives the player.
enum PowerUpKind {
  /// Permanently adds one ball to every future volley.
  extraBall,

  /// Doubles the volley size for the next turn only.
  multiBall,

  /// Clears the row it sits on.
  bomb,
}

/// A collectible sitting in the grid. Balls pass through it.
class PowerUp {
  int column;
  double row;
  final PowerUpKind kind;
  bool collected = false;

  PowerUp({required this.column, required this.row, required this.kind});

  Offset get center => Offset(column + 0.5, row + 0.5);
  double get radius => 0.26;
}

/// A ball in flight.
class Ball {
  Offset position;
  Offset velocity;
  bool active;

  /// Steel bricks only take one hit per ball per volley; this remembers which
  /// bricks this ball has already damaged.
  final Set<Brick> struck = {};

  Ball({required this.position, required this.velocity, this.active = true});
}
