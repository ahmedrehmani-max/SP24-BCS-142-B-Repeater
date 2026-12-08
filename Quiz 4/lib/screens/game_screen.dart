import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../game/entities.dart';
import '../game/game_world.dart';
import '../game/level_builder.dart';
import '../services/audio_service.dart';
import '../state/game_controller.dart';
import '../widgets/game_painter.dart';
import '../widgets/ui_kit.dart';

/// The playfield, HUD and the pause / result overlays.
class GameScreen extends StatefulWidget {
  final bool endless;
  final int level;

  const GameScreen({super.key, required this.endless, this.level = 1});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  final controller = GameController();
  late final Ticker _ticker = Ticker(_onTick);

  Duration _lastFrame = Duration.zero;
  double _glowPhase = 0;
  bool ready = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await controller.startGame(
      endless: widget.endless,
      level: widget.level,
    );
    if (!mounted) return;
    setState(() => ready = true);
    _ticker.start(this);
  }

  void _onTick(Duration elapsed) {
    final dt = _lastFrame == Duration.zero
        ? 0.016
        : (elapsed - _lastFrame).inMicroseconds / 1e6;
    _lastFrame = elapsed;

    _glowPhase = (_glowPhase + dt * 0.6) % 1.0;
    controller.tick(dt);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    controller.dispose();
    super.dispose();
  }

  /// Converts a touch inside the board into grid coordinates.
  Offset _toGrid(Offset local, Size size) {
    final unit = size.width / fieldColumns;
    return Offset(local.dx / unit, local.dy / unit);
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) {
      return const Scaffold(
        backgroundColor: Color(0xFF0A0E22),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return ChangeNotifierProvider<GameController>.value(
      value: controller,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0E22),
        body: SafeArea(
          child: Consumer<GameController>(
            builder: (context, game, _) => Column(
              children: [
                _hud(game),
                Expanded(child: _board(game)),
                _footer(game),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------------- HUD

  Widget _hud(GameController game) {
    final world = game.world;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Row(
        children: [
          _roundButton(
            Icons.home_rounded,
            'Home',
            () {
              AudioService.instance.play(Sfx.click);
              Navigator.pop(context);
            },
          ),
          const Spacer(),
          StatTile(label: 'Score', value: '${world.score}'),
          const SizedBox(width: 18),
          StatTile(
            label: widget.endless ? 'Rows' : 'Level',
            value: widget.endless ? '${world.rowsSpawned}' : '${world.level}',
          ),
          const SizedBox(width: 18),
          StatTile(
            label: 'Best',
            value: '${game.bestScore}',
            color: const Color(0xFFFACC15),
          ),
          const Spacer(),
          _roundButton(
            game.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            game.paused ? 'Resume' : 'Pause',
            game.togglePause,
          ),
        ],
      ),
    );
  }

  Widget _roundButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.12),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- board

  Widget _board(GameController game) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The field keeps its aspect ratio whatever space it is given.
        final unit = (constraints.maxWidth / fieldColumns)
            .clamp(0.0, constraints.maxHeight / fieldHeight);
        final boardSize = Size(unit * fieldColumns, unit * fieldHeight);

        return Center(
          child: SizedBox(
            width: boardSize.width,
            height: boardSize.height,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (d) =>
                  game.updateAim(_toGrid(d.localPosition, boardSize)),
              onPanUpdate: (d) =>
                  game.updateAim(_toGrid(d.localPosition, boardSize)),
              onPanEnd: (_) => game.releaseAim(),
              onPanCancel: game.cancelAim,
              onTapUp: (d) {
                // A plain tap aims and fires in one go.
                game.updateAim(_toGrid(d.localPosition, boardSize));
                game.releaseAim();
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: GamePainter(
                          world: game.world,
                          preview: game.previewPath(),
                          glowPhase: _glowPhase,
                        ),
                      ),
                    ),
                    if (game.paused) _pauseOverlay(game),
                    if (game.isLevelComplete) _levelCompleteOverlay(game),
                    if (game.isOver) _gameOverOverlay(game),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _footer(GameController game) {
    final world = game.world;
    final hint = switch (world.phase) {
      WorldPhase.aiming => 'Drag to aim, release to shoot',
      WorldPhase.firing => 'Balls in play…',
      _ => '',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
      child: Column(
        children: [
          Text(
            hint,
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _control(Icons.refresh_rounded, 'Restart', game.restart),
              const SizedBox(width: 10),
              _control(
                game.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                game.paused ? 'Resume' : 'Pause',
                game.togglePause,
              ),
              const SizedBox(width: 10),
              _control(
                AudioService.instance.soundOn
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                'Sound',
                () {
                  setState(() {
                    AudioService.instance.soundOn =
                        !AudioService.instance.soundOn;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _control(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: Colors.white.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 80,
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(height: 3),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ overlays

  Widget _overlay({required List<Widget> children}) => Positioned.fill(
        child: Container(
          color: Colors.black.withValues(alpha: 0.78),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: children,
            ),
          ),
        ),
      );

  Widget _pauseOverlay(GameController game) => _overlay(
        children: [
          const Text(
            'Paused',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          MenuButton(
            icon: Icons.play_arrow_rounded,
            label: 'Resume',
            onPressed: game.resume,
          ),
          MenuButton(
            icon: Icons.refresh_rounded,
            label: 'Restart',
            colors: const [Color(0xFFF59E0B), Color(0xFFF97316)],
            onPressed: game.restart,
          ),
          MenuButton(
            icon: Icons.home_rounded,
            label: 'Main Menu',
            colors: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );

  Widget _levelCompleteOverlay(GameController game) => _overlay(
        children: [
          const Icon(Icons.emoji_events_rounded,
              color: Color(0xFFFACC15), size: 60),
          const SizedBox(height: 8),
          const Text(
            'Level Complete!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (game.newRecord)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'New best score',
                style: TextStyle(color: Color(0xFFFACC15)),
              ),
            ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              StatTile(label: 'Score', value: '${game.world.score}'),
              StatTile(label: 'Turns', value: '${game.world.turn}'),
              StatTile(label: 'Balls', value: '${game.world.ballCount}'),
            ],
          ),
          const SizedBox(height: 18),
          if (game.world.level < LevelBuilder.totalLevels)
            MenuButton(
              icon: Icons.skip_next_rounded,
              label: 'Next Level',
              onPressed: game.advanceLevel,
            ),
          MenuButton(
            icon: Icons.replay_rounded,
            label: 'Replay',
            colors: const [Color(0xFFF59E0B), Color(0xFFF97316)],
            onPressed: game.restart,
          ),
          MenuButton(
            icon: Icons.home_rounded,
            label: 'Main Menu',
            colors: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );

  Widget _gameOverOverlay(GameController game) => _overlay(
        children: [
          const Icon(Icons.sentiment_dissatisfied_rounded,
              color: Color(0xFFF87171), size: 58),
          const SizedBox(height: 8),
          const Text(
            'Game Over',
            style: TextStyle(
              color: Colors.white,
              fontSize: 29,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            game.newRecord ? 'New high score!' : 'Best: ${game.bestScore}',
            style: TextStyle(
              color: game.newRecord
                  ? const Color(0xFFFACC15)
                  : Colors.white70,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              StatTile(label: 'Score', value: '${game.world.score}'),
              StatTile(label: 'Turns', value: '${game.world.turn}'),
              StatTile(
                label: 'Bricks',
                value: '${game.bricksBrokenThisRun}',
              ),
            ],
          ),
          const SizedBox(height: 18),
          MenuButton(
            icon: Icons.refresh_rounded,
            label: 'Try Again',
            onPressed: game.restart,
          ),
          MenuButton(
            icon: Icons.home_rounded,
            label: 'Main Menu',
            colors: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );
}

/// Minimal frame ticker. Flutter's scheduler drives the loop; this keeps the
/// game screen free of a full AnimationController it does not need.
class Ticker {
  final void Function(Duration) onTick;
  Ticker(this.onTick);

  late final _ticker = _TickerBinding(onTick);
  void start(TickerProvider vsync) => _ticker.start(vsync);
  void dispose() => _ticker.dispose();
}

class _TickerBinding {
  final void Function(Duration) onTick;
  AnimationController? _controller;

  _TickerBinding(this.onTick);

  void start(TickerProvider vsync) {
    _controller = AnimationController(
      vsync: vsync,
      duration: const Duration(days: 1),
    )..addListener(() {
        onTick(_controller!.lastElapsedDuration ?? Duration.zero);
      });
    _controller!.forward();
  }

  void dispose() => _controller?.dispose();
}
