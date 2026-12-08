import 'package:flutter/material.dart';

import '../widgets/ui_kit.dart';

/// Instructions and what each pick-up does.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  static const _rules = <(IconData, String, String)>[
    (
      Icons.touch_app_rounded,
      'Aim and shoot',
      'Drag anywhere on the board to aim — the dotted line shows where the '
          'balls will go. Release to fire the whole volley.',
    ),
    (
      Icons.tag_rounded,
      'Numbers are hits',
      'The number on a brick is how many more times it must be struck. Every '
          'ball that touches it takes one off.',
    ),
    (
      Icons.sports_baseball_rounded,
      'Balls bounce',
      'Balls rebound off the walls, the ceiling and the bricks. A good angle '
          'can keep one ricocheting for a long time.',
    ),
    (
      Icons.vertical_align_bottom_rounded,
      'Rows move down',
      'After every turn the bricks drop one row and a new row appears. The '
          'next shot starts where your first ball landed.',
    ),
    (
      Icons.warning_amber_rounded,
      'Watch the red line',
      'If any brick reaches the dashed line at the bottom, the game ends.',
    ),
    (
      Icons.auto_awesome_rounded,
      'Clear the board',
      'In Levels mode, destroying every brick finishes the level. Endless '
          'mode keeps going until the bricks reach the line.',
    ),
  ];

  static const _pickups = <(Color, String, String, String)>[
    (
      Color(0xFF38BDF8),
      '+1',
      'Extra ball',
      'Adds one ball to every future volley — these are what make big turns '
          'possible.',
    ),
    (
      Color(0xFFA78BFA),
      'x2',
      'Multi-ball',
      'Doubles your volley for the next turn only.',
    ),
    (
      Color(0xFFF87171),
      '*',
      'Bomb',
      'Clears the whole row it is sitting on.',
    ),
  ];

  static const _bricks = <(Color, String, String)>[
    (Color(0xFF22D3EE), 'Normal', 'Takes one hit per ball touch.'),
    (
      Color(0xFF94A3B8),
      'Steel (hatched)',
      'Each ball can only damage it once per turn.',
    ),
    (
      Color(0xFFEF4444),
      'Explosive (glowing)',
      'Destroys the bricks around it when it breaks.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const ScreenHeader(title: 'How to Play'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 26),
                  children: [
                    for (final (icon, title, body) in _rules)
                      _card(
                        leading: Icon(icon, color: const Color(0xFF38BDF8)),
                        title: title,
                        body: body,
                      ),
                    const SizedBox(height: 10),
                    const _Heading('Pick-ups'),
                    for (final (color, badge, title, body) in _pickups)
                      _card(
                        leading: _badge(color, badge),
                        title: title,
                        body: body,
                      ),
                    const SizedBox(height: 10),
                    const _Heading('Brick types'),
                    for (final (color, title, body) in _bricks)
                      _card(
                        leading: Container(
                          width: 26,
                          height: 18,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        title: title,
                        body: body,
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

  static Widget _badge(Color color, String text) => Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
        ),
      );

  static Widget _card({
    required Widget leading,
    required String title,
    required String body,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 32, child: Center(child: leading)),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    body,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
