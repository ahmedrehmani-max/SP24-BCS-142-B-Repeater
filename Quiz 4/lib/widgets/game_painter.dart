import 'dart:math';

import 'package:flutter/material.dart';

import '../game/entities.dart';
import '../game/game_world.dart';

/// Draws the playfield.
///
/// The look is 2D geometry shaded to read as 3D: every brick gets a lit top
/// edge, a shaded bottom edge, a drop shadow and a specular band, and the
/// balls are drawn as spheres with a highlight and a contact shadow.
class GamePainter extends CustomPainter {
  final GameWorld world;
  final List<Offset> preview;
  final double glowPhase;

  GamePainter({
    required this.world,
    required this.preview,
    required this.glowPhase,
  });

  /// Pixels per grid unit.
  late double unit;

  Offset _p(Offset gridPoint) =>
      Offset(gridPoint.dx * unit, gridPoint.dy * unit);

  @override
  void paint(Canvas canvas, Size size) {
    unit = size.width / fieldColumns;

    _paintBackdrop(canvas, size);
    _paintDangerLine(canvas, size);
    for (final brick in world.bricks) {
      _paintBrick(canvas, brick);
    }
    for (final powerUp in world.powerUps) {
      _paintPowerUp(canvas, powerUp);
    }
    _paintPreview(canvas);
    for (final ball in world.balls) {
      if (ball.active) _paintBall(canvas, ball.position);
    }
    _paintLauncher(canvas);
  }

  // --------------------------------------------------------------- scene

  void _paintBackdrop(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF131A3A), Color(0xFF0A0E22)],
        ).createShader(rect),
    );

    // Faint floor grid, which gives the field a sense of depth.
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    for (var column = 1; column < fieldColumns; column++) {
      canvas.drawLine(
        Offset(column * unit, 0),
        Offset(column * unit, size.height),
        grid,
      );
    }
    for (var row = 1; row < fieldHeight; row++) {
      canvas.drawLine(
        Offset(0, row * unit),
        Offset(size.width, row * unit),
        grid,
      );
    }
  }

  void _paintDangerLine(Canvas canvas, Size size) {
    final y = dangerRow * unit;
    final paint = Paint()
      ..color = const Color(0xFFEF4444).withValues(alpha: 0.5)
      ..strokeWidth = 2;

    // Dashed, so it reads as a warning marker rather than a wall.
    const dash = 14.0;
    for (var x = 0.0; x < size.width; x += dash * 2) {
      canvas.drawLine(Offset(x, y), Offset(x + dash, y), paint);
    }
  }

  // -------------------------------------------------------------- bricks

  /// Colour ramp from fresh (cyan) through warm to nearly broken (red).
  Color _brickColor(Brick brick) {
    const stops = [
      Color(0xFF22D3EE),
      Color(0xFF34D399),
      Color(0xFFFACC15),
      Color(0xFFFB923C),
      Color(0xFFEF4444),
    ];
    final t = brick.damage.clamp(0.0, 1.0) * (stops.length - 1);
    final index = t.floor().clamp(0, stops.length - 2);
    return Color.lerp(stops[index], stops[index + 1], t - index)!;
  }

  void _paintBrick(Canvas canvas, Brick brick) {
    final rect = Rect.fromLTRB(
      brick.rect.left * unit,
      brick.rect.top * unit,
      brick.rect.right * unit,
      brick.rect.bottom * unit,
    );
    final radius = Radius.circular(unit * 0.12);
    final body = RRect.fromRectAndRadius(rect, radius);
    final base = _brickColor(brick);

    // Drop shadow beneath and to the right, as if lit from the top left.
    canvas.drawRRect(
      body.shift(Offset(unit * 0.05, unit * 0.07)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.06),
    );

    // Main face.
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(base, Colors.white, 0.35)!,
            base,
            Color.lerp(base, Colors.black, 0.40)!,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(rect),
    );

    // Lit top-left bevel.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height * 0.30),
        radius,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );

    // Shaded bottom edge.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          rect.left,
          rect.bottom - rect.height * 0.18,
          rect.width,
          rect.height * 0.18,
        ),
        radius,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    // Rim light around the edge.
    canvas.drawRRect(
      body.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Color.lerp(base, Colors.white, 0.55)!
            .withValues(alpha: 0.75),
    );

    _paintBrickKind(canvas, brick, rect, radius);
    _paintHitCount(canvas, brick, rect);
  }

  /// Steel gets a cross-hatched plate, explosive gets a pulsing glow.
  void _paintBrickKind(Canvas canvas, Brick brick, Rect rect, Radius radius) {
    switch (brick.kind) {
      case BrickKind.normal:
        return;
      case BrickKind.steel:
        final hatch = Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..strokeWidth = 1.2;
        for (var i = -rect.height; i < rect.width; i += unit * 0.16) {
          canvas.drawLine(
            Offset(rect.left + i, rect.bottom),
            Offset(rect.left + i + rect.height, rect.top),
            hatch,
          );
        }
      case BrickKind.explosive:
        final pulse = 0.35 + 0.25 * sin(glowPhase * 2 * pi);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, radius).deflate(1),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFFFF4D4D).withValues(alpha: pulse)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.07),
        );
    }
  }

  void _paintHitCount(Canvas canvas, Brick brick, Rect rect) {
    final painter = TextPainter(
      text: TextSpan(
        text: '${brick.hits}',
        style: TextStyle(
          color: Colors.white,
          fontSize: unit * (brick.hits >= 100 ? 0.26 : 0.34),
          fontWeight: FontWeight.w800,
          shadows: const [
            Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      rect.center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  // ------------------------------------------------------------ pick-ups

  void _paintPowerUp(Canvas canvas, PowerUp powerUp) {
    final center = _p(powerUp.center);
    final radius = powerUp.radius * unit;
    final pulse = 1 + 0.08 * sin(glowPhase * 2 * pi);

    final (color, icon) = switch (powerUp.kind) {
      PowerUpKind.extraBall => (const Color(0xFF38BDF8), '+1'),
      PowerUpKind.multiBall => (const Color(0xFFA78BFA), 'x2'),
      PowerUpKind.bomb => (const Color(0xFFF87171), '*'),
    };

    canvas.drawCircle(
      center,
      radius * 1.5 * pulse,
      Paint()
        ..color = color.withValues(alpha: 0.28)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.10),
    );
    canvas.drawCircle(
      center,
      radius * pulse,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          colors: [
            Color.lerp(color, Colors.white, 0.65)!,
            color,
            Color.lerp(color, Colors.black, 0.35)!,
          ],
        ).createShader(
          Rect.fromCircle(center: center, radius: radius * pulse),
        ),
    );
    canvas.drawCircle(
      center,
      radius * pulse,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.75),
    );

    final painter = TextPainter(
      text: TextSpan(
        text: icon,
        style: TextStyle(
          color: Colors.white,
          fontSize: unit * 0.24,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  // --------------------------------------------------------------- balls

  void _paintBall(Canvas canvas, Offset gridPosition) {
    final center = _p(gridPosition);
    final radius = ballRadius * unit;

    // Glow, so a fast ball leaves a sense of motion.
    canvas.drawCircle(
      center,
      radius * 2.1,
      Paint()
        ..color = const Color(0xFF93C5FD).withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius),
    );
    // Contact shadow.
    canvas.drawCircle(
      center + Offset(radius * 0.3, radius * 0.4),
      radius,
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    // Sphere.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.45, -0.55),
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFBFDBFE),
            Color(0xFF3B82F6),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    // Specular dot.
    canvas.drawCircle(
      center + Offset(-radius * 0.35, -radius * 0.42),
      radius * 0.26,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
  }

  // ------------------------------------------------------- aim + launcher

  void _paintPreview(Canvas canvas) {
    if (preview.length < 2) return;

    for (var i = 1; i < preview.length; i++) {
      final fade = 1 - i / preview.length;
      canvas.drawCircle(
        _p(preview[i]),
        unit * 0.045,
        Paint()..color = Colors.white.withValues(alpha: 0.12 + fade * 0.55),
      );
    }
  }

  void _paintLauncher(Canvas canvas) {
    final center = _p(world.launcher);
    final radius = unit * 0.20;

    canvas.drawCircle(
      center,
      radius * 1.9,
      Paint()
        ..color = const Color(0xFF60A5FA).withValues(alpha: 0.25)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.8),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          colors: const [Color(0xFFE0F2FE), Color(0xFF2563EB)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Count of balls waiting to fire.
    if (world.phase == WorldPhase.aiming) {
      final painter = TextPainter(
        text: TextSpan(
          text: 'x${world.volleySize}',
          style: TextStyle(
            color: Colors.white,
            fontSize: unit * 0.20,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        center + Offset(-painter.width / 2, radius * 1.3),
      );
    }
  }

  @override
  bool shouldRepaint(GamePainter old) => true;
}
