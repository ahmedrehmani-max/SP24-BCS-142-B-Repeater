import 'dart:math';

import 'package:flutter/material.dart';

import '../game/level_builder.dart';
import '../services/audio_service.dart';
import '../state/storage.dart';
import '../widgets/ui_kit.dart';
import 'achievements_screen.dart';
import 'game_screen.dart';
import 'how_to_play_screen.dart';
import 'levels_screen.dart';
import 'settings_screen.dart';

/// Main menu.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _storage = Storage.instance;

  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  int unlocked = 1;
  int endlessBest = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
    AudioService.instance.startMusic();
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final level = await _storage.unlockedLevel();
    final best = await _storage.endlessBest();
    if (!mounted) return;
    setState(() {
      unlocked = level;
      endlessBest = best;
    });
  }

  Future<void> _open(Widget screen) async {
    AudioService.instance.play(Sfx.click);
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    await _refresh();
  }

  Future<void> _confirmExit() async {
    AudioService.instance.play(Sfx.click);
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151C44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Exit game', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Your progress is saved. Leave the game?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      await AudioService.instance.stopMusic();
      if (mounted) Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 12, 26, 22),
            child: Column(
              children: [
                const SizedBox(height: 6),
                const Text(
                  'BRICK',
                  style: TextStyle(
                    color: Color(0xFF38BDF8),
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 7,
                    height: 1,
                  ),
                ),
                const Text(
                  'BREAKER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Ball Shooting Game',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 10),
                _preview(),
                const SizedBox(height: 10),
                MenuButton(
                  icon: Icons.play_arrow_rounded,
                  label: 'Play  —  Level $unlocked',
                  onPressed: () =>
                      _open(GameScreen(endless: false, level: unlocked)),
                ),
                MenuButton(
                  icon: Icons.all_inclusive_rounded,
                  label: endlessBest > 0
                      ? 'Endless  —  Best $endlessBest'
                      : 'Endless Mode',
                  colors: const [Color(0xFFA855F7), Color(0xFFEC4899)],
                  onPressed: () => _open(const GameScreen(endless: true)),
                ),
                MenuButton(
                  icon: Icons.grid_view_rounded,
                  label: 'Levels',
                  colors: const [Color(0xFF10B981), Color(0xFF34D399)],
                  onPressed: () => _open(const LevelsScreen()),
                ),
                MenuButton(
                  icon: Icons.emoji_events_rounded,
                  label: 'Achievements',
                  colors: const [Color(0xFFF59E0B), Color(0xFFFACC15)],
                  onPressed: () => _open(const AchievementsScreen()),
                ),
                MenuButton(
                  icon: Icons.help_outline_rounded,
                  label: 'How to Play',
                  colors: const [Color(0xFF14B8A6), Color(0xFF2DD4BF)],
                  onPressed: () => _open(const HowToPlayScreen()),
                ),
                MenuButton(
                  icon: Icons.settings_rounded,
                  label: 'Settings',
                  colors: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  onPressed: () => _open(const SettingsScreen()),
                ),
                MenuButton(
                  icon: Icons.exit_to_app_rounded,
                  label: 'Exit',
                  colors: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
                  onPressed: _confirmExit,
                ),
                const SizedBox(height: 6),
                Text(
                  '${LevelBuilder.totalLevels} levels  •  plays offline',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A few bricks and a bouncing ball under the title.
  Widget _preview() {
    return SizedBox(
      height: 96,
      child: AnimatedBuilder(
        animation: _float,
        builder: (context, _) => CustomPaint(
          painter: _PreviewPainter(_float.value),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  final double t;
  _PreviewPainter(this.t);

  static const _colors = [
    Color(0xFF22D3EE),
    Color(0xFF34D399),
    Color(0xFFFACC15),
    Color(0xFFFB923C),
    Color(0xFFEF4444),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const columns = 5;
    final brickWidth = size.width / (columns + 1);
    final brickHeight = brickWidth * 0.5;
    final left = brickWidth / 2;

    for (var i = 0; i < columns; i++) {
      final rect = Rect.fromLTWH(
        left + i * brickWidth + 3,
        18,
        brickWidth - 6,
        brickHeight,
      );
      final body = RRect.fromRectAndRadius(rect, const Radius.circular(5));
      final base = _colors[i % _colors.length];

      canvas.drawRRect(
        body.shift(const Offset(2, 3)),
        Paint()..color = Colors.black.withValues(alpha: 0.4),
      );
      canvas.drawRRect(
        body,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(base, Colors.white, 0.35)!,
              base,
              Color.lerp(base, Colors.black, 0.4)!,
            ],
          ).createShader(rect),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height * 0.3),
          const Radius.circular(5),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.22),
      );
    }

    // Ball arcing under the bricks.
    final x = size.width * (0.15 + 0.7 * (0.5 + 0.5 * sin(t * 2 * pi)));
    final y = 72 - 16 * (0.5 + 0.5 * sin(t * 4 * pi)).abs();
    final center = Offset(x, y);

    canvas.drawCircle(
      center,
      13,
      Paint()
        ..color = const Color(0xFF93C5FD).withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawCircle(
      center,
      7,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.45, -0.55),
          colors: [Color(0xFFFFFFFF), Color(0xFFBFDBFE), Color(0xFF3B82F6)],
        ).createShader(Rect.fromCircle(center: center, radius: 7)),
    );
    canvas.drawCircle(
      center + const Offset(-2.4, -2.9),
      1.9,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_PreviewPainter old) => old.t != t;
}
