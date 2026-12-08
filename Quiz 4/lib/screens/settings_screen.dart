import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../game/level_builder.dart';
import '../services/audio_service.dart';
import '../state/settings_controller.dart';
import '../state/storage.dart';
import '../widgets/ui_kit.dart';

/// Music, sound effects, vibration and a progress reset.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const ScreenHeader(title: 'Settings'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                  children: [
                    _tile(
                      icon: Icons.music_note_rounded,
                      title: 'Background music',
                      subtitle: 'Plays on the menu and during a game',
                      value: settings.musicOn,
                      onChanged: settings.setMusic,
                    ),
                    _tile(
                      icon: Icons.volume_up_rounded,
                      title: 'Sound effects',
                      subtitle: 'Shooting, bouncing, bricks and power-ups',
                      value: settings.soundOn,
                      onChanged: (v) {
                        settings.setSound(v);
                        if (v) AudioService.instance.play(Sfx.click);
                      },
                    ),
                    _tile(
                      icon: Icons.vibration_rounded,
                      title: 'Vibration',
                      subtitle: 'Haptic feedback when bricks break',
                      value: settings.vibrationOn,
                      onChanged: (v) {
                        settings.setVibration(v);
                        if (v) AudioService.instance.buzz();
                      },
                    ),
                    const SizedBox(height: 20),
                    MenuButton(
                      icon: Icons.restart_alt_rounded,
                      label: 'Reset progress',
                      colors: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
                      onPressed: () => _confirmReset(context),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Levels, high scores and these settings are saved on '
                      'this device and restored next time you open the game. '
                      'The game runs fully offline.',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: SwitchListTile(
          value: value,
          onChanged: onChanged,
          activeThumbColor: const Color(0xFF38BDF8),
          secondary: Icon(icon, color: Colors.white),
          title: Text(title, style: const TextStyle(color: Colors.white)),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ),
      );

  Future<void> _confirmReset(BuildContext context) async {
    AudioService.instance.play(Sfx.click);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151C44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Reset progress',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'This clears every unlocked level and high score.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await Storage.instance.resetProgress(LevelBuilder.totalLevels);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Progress reset')),
    );
  }
}
