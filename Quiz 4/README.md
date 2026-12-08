# Quiz 4 — Brick Breaker: Ball Shooting Game

**CSC303 – Mobile Application Development · Quiz No. 4 (CLO-3)**

A 2D brick breaker built with Flutter and Dart. Aim, fire a volley of balls at
numbered bricks, and clear the board before the bricks reach the line. The
visuals are 2D geometry shaded to read as 3D — bevelled bricks with lit edges
and drop shadows, and balls drawn as lit spheres.

## Features

**Home screen** — Play (resumes your level), Endless Mode, Levels,
Achievements, How to Play, Settings and Exit, over an animated preview of
bricks and a bouncing ball.

**Core gameplay** — drag to aim with a dotted trajectory guide, release to
fire the whole volley. Every brick shows the number of hits it still needs.

**Ball physics** — balls bounce off walls, ceiling and bricks with proper
circle-against-rectangle collision. The reflection flips whichever axis the
ball entered from, and each frame is sub-stepped so a fast ball cannot pass
through a brick between positions.

**Multi-ball** — you start with three balls and collect more. Every ball in
the volley fires from the same point in sequence, and the next turn launches
from wherever the first ball landed.

**Power-ups**

| Pick-up | Effect |
|---|---|
| **+1** | Adds a ball to every future volley |
| **x2** | Doubles the volley for the next turn only |
| **✱** | Clears the entire row it sits on |

**Brick types** — normal, *steel* (hatched; each ball can only damage it once
per turn) and *explosive* (glowing; takes its neighbours with it).

**Progression** — 15 levels with five repeating layout patterns
(solid, pyramid, edges, centre block, checkerboard), rising brick strength and
density, plus an **Endless Mode** that never stops feeding rows.

**Scoring** — a point per hit, a bonus per brick destroyed that scales with
the level, and a clear bonus. Best scores are kept per level and for endless.

**Controls** — Pause (with resume / restart / main menu), Restart, Home, and a
sound toggle on the game screen.

**Audio** — looping background music plus effects for shooting, bouncing,
brick hits, breaks, power-ups, level complete and game over, with vibration.
Each has its own switch in Settings.

**Local storage** — unlocked levels, best score per level, endless high score
and rows survived, lifetime bricks broken and games played, and the audio
settings. Everything is restored on next launch and the game runs fully
offline.

## How a turn works

1. Aim and fire; the volley leaves the launcher one ball at a time.
2. Balls bounce until each one reaches the floor.
3. The next launcher position is where the **first** ball landed.
4. Every brick shifts down one row and a new row appears at the top.
5. If a brick reaches the dashed line, the game ends.

A level stops sending new rows after its quota, so the board can actually be
emptied — that is what completing a level means. Endless mode never stops.

## Project structure

```
lib/
  main.dart                       entry point, theme, Provider setup
  game/entities.dart              field constants, Brick, Ball, PowerUp
  game/game_world.dart            physics, collisions, rules, turn flow
  game/level_builder.dart         board generation and difficulty curve
  state/game_controller.dart      game loop, sound, saving
  state/settings_controller.dart  audio and vibration preferences
  state/storage.dart              SharedPreferences persistence
  services/audio_service.dart     music, effects, vibration
  screens/home_screen.dart        main menu
  screens/game_screen.dart        board, HUD, controls, overlays
  screens/levels_screen.dart      level grid
  screens/achievements_screen.dart  stats and badges
  screens/how_to_play_screen.dart instructions
  screens/settings_screen.dart    audio, vibration, reset
  widgets/game_painter.dart       the 3D-style renderer
  widgets/ui_kit.dart             shared background, buttons, stat tiles
assets/audio/                     music and sound effects
test/widget_test.dart             21 tests on physics, rules and generation
```

`game/` has no Flutter dependency beyond `Offset`, so the rules and physics
are unit tested directly rather than through the UI.

## Technical notes

| Requirement | Choice |
|---|---|
| Framework / language | Flutter, Dart |
| Platform | Android |
| State management | Provider (`ChangeNotifier`) |
| Local storage | SharedPreferences |
| Audio | `audioplayers`, `vibration` |
| Graphics | `CustomPainter` with gradients, bevels and shadows |
| Game loop | `AnimationController` ticker with a clamped delta |
| Collision | circle-vs-AABB with penetration resolve and sub-stepping |

The playfield is measured in grid units (one brick = 1×1, seven columns wide)
and the painter scales it to whatever space it is given, so the board fits any
screen without changing the physics.

## Running it

```bash
flutter pub get
flutter run
flutter test
flutter build apk --release
```

## Screenshots

| Home screen | Gameplay |
|---|---|
| ![Home](screenshots/01_home.png) | ![Gameplay](screenshots/02_gameplay.png) |

| Aiming with the trajectory guide | Balls in flight |
|---|---|
| ![Aiming](screenshots/03_aiming.png) | ![In flight](screenshots/04_balls_in_flight.png) |

| Bricks damaged, rows advancing | Power-ups on the board |
|---|---|
| ![Progress](screenshots/05_progress.png) | ![Power-ups](screenshots/06_volley.png) |

| Pause menu | Game over with high score |
|---|---|
| ![Pause](screenshots/07_pause.png) | ![Game over](screenshots/08_game_over.png) |

| Level selection | Achievements |
|---|---|
| ![Levels](screenshots/09_levels.png) | ![Achievements](screenshots/10_achievements.png) |

| How to play | Settings |
|---|---|
| ![How to play](screenshots/11_how_to_play.png) | ![Settings](screenshots/12_settings.png) |

Endless mode — the counter switches from Level to Rows, and the volley has
grown to five balls:

![Endless mode](screenshots/13_endless_mode.png)
