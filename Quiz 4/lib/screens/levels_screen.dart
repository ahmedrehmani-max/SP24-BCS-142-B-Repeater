import 'package:flutter/material.dart';

import '../game/level_builder.dart';
import '../services/audio_service.dart';
import '../state/storage.dart';
import '../widgets/ui_kit.dart';
import 'game_screen.dart';

/// Grid of levels: which are unlocked and the best score on each.
class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  final _storage = Storage.instance;

  int unlocked = 1;
  Map<int, int> scores = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final level = await _storage.unlockedLevel();
    final best = await _storage.allLevelScores(LevelBuilder.totalLevels);
    if (!mounted) return;
    setState(() {
      unlocked = level;
      scores = best;
      loading = false;
    });
  }

  Future<void> _play(int level) async {
    AudioService.instance.play(Sfx.click);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(endless: false, level: level),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    // A level is cleared only when it unlocked the next one; a best score
    // alone just means it was played.
    final cleared = (unlocked - 1).clamp(0, LevelBuilder.totalLevels);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: 'Levels',
                trailing: Text(
                  '$cleared / ${LevelBuilder.totalLevels}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
              Expanded(
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : GridView.builder(
                        padding: const EdgeInsets.all(18),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: LevelBuilder.totalLevels,
                        itemBuilder: (context, index) {
                          final level = index + 1;
                          return _tile(
                            level,
                            scores[level] ?? 0,
                            locked: level > unlocked,
                            cleared: level < unlocked,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(
    int level,
    int score, {
    required bool locked,
    required bool cleared,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: locked ? null : () => _play(level),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: locked
                  ? [Colors.white10, Colors.white10]
                  : cleared
                      ? const [Color(0xFF10B981), Color(0xFF34D399)]
                      : const [Color(0xFF3B82F6), Color(0xFF06B6D4)],
            ),
            border: Border.all(
              color: locked ? Colors.white12 : Colors.white24,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (locked)
                const Icon(Icons.lock_rounded,
                    color: Colors.white38, size: 24)
              else ...[
                Text(
                  '$level',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  score > 0 ? '$score' : 'new',
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
