import 'package:flutter/material.dart';

import '../game/level_builder.dart';
import '../state/storage.dart';
import '../widgets/ui_kit.dart';

/// Lifetime progress: levels cleared, high scores and badges.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final _storage = Storage.instance;

  Map<int, int> scores = {};
  int unlocked = 1;
  int endlessBest = 0;
  int endlessRows = 0;
  int bricksBroken = 0;
  int gamesPlayed = 0;
  bool loading = true;

  static const _total = LevelBuilder.totalLevels;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await _storage.allLevelScores(_total);
    final unlockedLevel = await _storage.unlockedLevel();
    final best = await _storage.endlessBest();
    final rows = await _storage.endlessBestRows();
    final bricks = await _storage.totalBricksBroken();
    final games = await _storage.gamesPlayed();
    if (!mounted) return;
    setState(() {
      scores = all;
      unlocked = unlockedLevel;
      endlessBest = best;
      endlessRows = rows;
      bricksBroken = bricks;
      gamesPlayed = games;
      loading = false;
    });
  }

  /// Only a finished level unlocks the next one, so this counts completions
  /// rather than levels that were merely attempted.
  int get cleared => (unlocked - 1).clamp(0, _total);
  int get totalScore => scores.values.fold(0, (a, b) => a + b);

  List<(IconData, String, String, bool)> get _badges => [
        (
          Icons.flag_rounded,
          'First Break',
          'Clear level 1',
          cleared >= 1,
        ),
        (
          Icons.local_fire_department_rounded,
          'Getting Going',
          'Clear 5 levels',
          cleared >= 5,
        ),
        (
          Icons.bolt_rounded,
          'Demolisher',
          'Break 500 bricks',
          bricksBroken >= 500,
        ),
        (
          Icons.all_inclusive_rounded,
          'Endurance',
          'Score 1000 in Endless',
          endlessBest >= 1000,
        ),
        (
          Icons.workspace_premium_rounded,
          'Halfway',
          'Clear ${(_total / 2).ceil()} levels',
          cleared >= (_total / 2).ceil(),
        ),
        (
          Icons.emoji_events_rounded,
          'Brick Master',
          'Clear all $_total levels',
          cleared >= _total,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const ScreenHeader(title: 'Achievements'),
              Expanded(
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 26),
                        children: [
                          _summary(),
                          const SizedBox(height: 18),
                          const Text(
                            'Badges',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final (icon, title, goal, earned) in _badges)
                            _badge(icon, title, goal, earned),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summary() {
    final progress = cleared / _total;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              StatTile(label: 'Levels', value: '$cleared/$_total'),
              StatTile(label: 'Total score', value: '$totalScore'),
              StatTile(label: 'Games', value: '$gamesPlayed'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              StatTile(label: 'Endless best', value: '$endlessBest'),
              StatTile(label: 'Rows survived', value: '$endlessRows'),
              StatTile(label: 'Bricks broken', value: '$bricksBroken'),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: Colors.white24,
              valueColor:
                  const AlwaysStoppedAnimation(Color(0xFFFACC15)),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${(progress * 100).round()}% complete',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, String title, String goal, bool earned) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: earned ? 0.13 : 0.05),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: earned ? const Color(0xFFFACC15) : Colors.white12,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: earned ? const Color(0xFFFACC15) : Colors.white24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: earned ? Colors.white : Colors.white38,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    goal,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (earned)
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF34D399)),
          ],
        ),
      );
}
