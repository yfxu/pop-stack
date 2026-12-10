# Island Pop — Game Planning Doc

Dec 9, 2026 · @Yifei

## Overview

Island Pop (working title) is a cross-platform iOS and Android remake of a minimalist 2016-era survival puzzle: tap a tile to pop its same-colour island, and a new row rises from the bottom after every tap. The goal is to survive as many turns as possible before the stack crosses the top of a 4 × 20 grid.

**Goals for v1**

- One shared codebase that ships to both stores with native-feeling performance (60 fps on mid-range phones).
- Tight, satisfying core loop: instant tap response, a "pop" animation and sound on every clear.
- A next-row preview, a 4 → 7 colour ramp, several preset colour schemes, and saved stats.
- A game engine built so power-ups can be added later without rewriting the turn logic.

**Non-goals for v1**

- Power-ups (designed for, not built).
- Online leaderboards, accounts, ads and in-app purchases.
- Tablet-specific layouts and landscape mode.

## Core gameplay rules

Every valid tap is one turn: pop the island, let gravity settle the columns, push the previewed row in at the bottom, then check for overflow.

**Board**

- The grid is 4 columns wide and 20 rows tall. Rows are counted from the bottom (row 0) to the top (row 19).
- Gravity pulls tiles down, so every column is always a gap-free stack sitting on the floor.
- A dashed danger line marks the top of the grid. A game starts with 6 pre-filled rows (tunable).

**Turn sequence**

1. The player taps a tile. Taps on empty cells are ignored and do not use a turn.
2. The engine finds the tapped tile's island: every tile of the same colour connected to it orthogonally (up, down, left, right). Diagonals do not connect.
3. The whole island pops, including single-tile islands, so the player can never get stuck.
4. Gravity applies: tiles above the popped cells fall to close the gaps.
5. The previewed row is pushed in at the bottom, lifting every column by one.
6. If any column is now taller than 20, the game is over.
7. Otherwise, the turn counter goes up, the colour ramp is checked, and a new preview row is generated.

**Next-row preview**

- The upcoming row is shown directly under the grid as a strip of 4 dimmed tiles, like the "next piece" box in Tetris clones.
- The preview is final: the row the player sees is exactly the row that gets pushed.
- The engine holds a queue of upcoming rows, so a deeper preview (2–3 rows) can be a setting later.

**Colour ramp (4 → 7)**

A game starts with 4 colours and unlocks one more at each turn threshold, up to 7. A new colour only appears in rows generated after it unlocks, so the preview never changes under the player.

| Active colours | Unlocks at turn |
| --- | --- |
| 4 | Start |
| 5 | 40 |
| 6 | 100 |
| 7 | 180 |

The thresholds are starting values to tune in playtesting. They live in one config object, not in game logic.

**Row generation**

- Each tile in a new row is picked uniformly at random from the active colours.
- The random generator is seeded per game, so any game can be replayed exactly for testing and bug reports.

**Scoring**

- 1 point for every tile popped. A 6-tile island scores 6.
- Turns survived are tracked separately and shown on the game-over screen.
- The score is computed by a swappable scoring rule, so combo or multiplier rules can be added later.

## Tech stack

Use Flutter (Dart): one codebase covers iOS and Android, it renders its own pixels for smooth animation, and a 4 × 20 grid needs no game engine.

| Option | Fit for this game | Main drawback |
| --- | --- | --- |
| **Flutter (chosen)** | Own renderer, strong animation APIs, simple UI screens, one language for engine and UI | Larger app size than native |
| React Native | Good for UI-heavy apps, large ecosystem | Animation-heavy screens need extra libraries to stay smooth |
| Unity | Built for games, strong tooling | Heavy for a 2D grid; menu screens are clunky; large builds |
| Godot | Light, free, good 2D | Weaker mobile store tooling and UI widgets |
| Native (Swift + Kotlin) | Best platform feel | Two codebases to build and keep in sync |

**Packages**

- State management: Riverpod (or a plain `ChangeNotifier` if the app stays small).
- Persistence: `shared_preferences` for settings; a versioned JSON file for stats and the saved game.
- Audio: a low-latency sound-effects package (for example `flutter_soloud`), so pop sounds can overlap without lag.
- Haptics: Flutter's built-in `HapticFeedback`.
- Rendering: plain widgets plus `CustomPainter` for the board. Flame is an option only if particle effects outgrow this.

## Architecture

The app has three layers: a pure-Dart game engine, a thin controller, and the Flutter UI. All game rules live in the engine, and nothing else changes the game state.

&#91;embedded content: app architecture · 3 layers + persistence\]

A tap travels down as an action. The engine returns the new state and a `TurnResult`. The UI animates that result, and the controller autosaves the state. Because the engine imports nothing from Flutter, it runs in plain Dart tests and replays.

**Folder layout**

```
lib/
  engine/   board, game_state, actions, pipeline, row_generator, progression, scoring, modifiers
  app/      controller, persistence/, audio/, haptics/
  ui/       screens/, board/, themes/
test/
  engine/   replays/   persistence/   golden/
```

## Data model and key algorithms

The board is stored as 4 column stacks rather than a 4 × 20 array. Because gravity always pulls tiles down, a column never has gaps, and gravity becomes a simple list filter.

**Core types (pure Dart, immutable)**

```dart
class Tile {
  final int id;          // unique per game; lets the UI animate the same tile as it moves
  final int colorIndex;  // 0..6, an index into the active theme's palette
}

class Cell { final int col; final int row; }  // row 0 = bottom

class Board {
  static const width = 4, height = 20;
  final List<List<Tile>> columns;  // columns[c][0] is the bottom tile
}

class GameState {
  final Board board;
  final List<List<int>> upcomingRows;  // preview queue, front = next row
  final int score, turn, activeColors;
  final RngState rng;
  final bool isOver;
}
```

Tiles store a colour index, never a real colour. Switching themes recolours the board instantly, and saved games stay valid across themes.

**Find the island (flood fill)**

Start a breadth-first search from the tapped cell. Visit the up, down, left and right neighbours that exist and share the colour index. Return the cells in visit order, so the UI can pop them outward from the tapped tile like a wave. At most 80 cells, so this is effectively instant.

**Gravity**

For each column, drop the popped tiles from the list. The tiles above shift down automatically. The engine records each surviving tile's old row and new row so the UI can animate the fall.

**Push a row**

Take the front row from the preview queue, insert one new tile at index 0 of each column, then refill the queue to its target length.

**Overflow check**

The game ends when any column length exceeds 20 after the push.

**Colour ramp**

`activeColors` is a pure function of the turn number and the threshold table. Each new preview row is generated with the current value.

**Turn result**

Every turn returns the new state plus a `TurnResult` that describes what happened: popped cells in wave order, tile moves (fall and rise), the pushed row, points gained, any colour unlocked, and whether the game ended. The UI animates from this record and never re-derives game logic.

**Invariant**

Tiles after a turn equal tiles before, minus the tiles popped, plus 4. A property test checks this rule.

## Power-up readiness (designed, not built)

v1 ships no power-ups. It does ship three seams that let them drop in later without touching the core turn logic: actions, a phase pipeline, and modifiers.

**1. Every input is an action.** The engine exposes one entry point, `apply(GameState, GameAction) → (GameState, TurnResult)`. v1 has a single action, `TapTile(cell)`. A future `UsePowerUp(kind, target)` is just another action type, and the UI, replays and saved games need no changes.

**2. The turn is a pipeline of phases.** The steps from the gameplay rules run as named phases: select cells → pop → score → gravity → push row → check overflow → advance progression. Each phase is its own function that reads and returns state, not one long method.

**3. Modifiers can hook into phases.** `GameState` holds a list of active modifiers (empty in v1). Each modifier can implement any of these optional hooks:

- `selectCells`: change which cells get popped.
- `shouldPushRow`: skip the push for this turn.
- `generateRow`: alter the next generated row.
- `scorePoints`: change the points for a clear.
- `onTurnEnd`: count down and expire itself.

Modifiers must be serialisable so saved games survive.

**Check against the original game's power-ups** (to prove the seams are enough; none of these are built):

| Power-up idea | How it would plug in |
| --- | --- |
| Crosshair: pop any one chosen tile | `UsePowerUp` action with a target cell; `selectCells` returns just that cell |
| −3: remove the bottom 3 rows | Action-only effect that pops rows 0–2; gravity and scoring run as normal |
| STOP: freeze new rows for a few turns | Modifier whose `shouldPushRow` returns false for N turns, then expires |

A right-hand column of the game screen stays free for future power-up buttons, as in the original layout.

## Colour schemes

The game ships 6 preset themes. Each one defines the whole screen plus 7 tile colours in a fixed order, so swapping themes mid-game just recolours every tile.

```dart
class GameTheme {
  final String id, name;
  final Color background, boardBackground, dangerLine, text, textMuted;
  final List<Color> tileColors;  // exactly 7; index = Tile.colorIndex
  final Brightness brightness;   // drives status bar and system UI
}
```

| Theme | Look |
| --- | --- |
| Lime (default) | Bright lime background, darker lime board, white type, as in the original screenshot |
| Midnight | Near-black background, saturated tiles |
| Paper | Off-white background, muted tiles |
| Ocean | Deep blue background, cool-toned tiles |
| Sunset | Warm coral and plum background, warm tiles |
| High contrast | Colour-blind-friendly palette with maximum separation between tiles |

**Rules for every palette**

- All 7 tile colours must be clearly distinct from each other and from the board background, including the 4 starting colours on their own.
- Each palette is checked with a colour-blindness simulator before it ships.
- A setting adds a small symbol to each tile colour (circle, triangle, and so on) for players who need it, in any theme.
- Tiles are perfect squares with no rounded corners and no gap between them, so a same-colour island reads as one solid shape. Adjacent colours must therefore stay distinct without a separator.

The chosen theme id is saved in settings. A theme picker shows a live mini-board in each theme.

## Stats and persistence

Stats are saved on the device as one versioned JSON file, updated once when each game ends. Nothing leaves the phone in v1.

| Stat | Type | Updated |
| --- | --- | --- |
| Games played | int | Game end |
| High score | int | Game end |
| Top 10 scores (score, turns, date) | list | Game end |
| Most turns survived | int | Game end |
| Total tiles popped | int | Game end |
| Total turns played | int | Game end |
| Biggest single island | int | Game end |
| Average score | derived | Computed on the stats screen |
| Last played | date | Game end |

**Storage**

| What | Where | Format |
| --- | --- | --- |
| Settings (theme, sound, haptics, tile symbols) | `shared_preferences` | Key/value |
| Stats | `stats.json` in the app documents folder | JSON with `schemaVersion` |
| Game in progress | `current_game.json` | Serialised `GameState`, including the RNG state |

**Rules**

- Writes go to a temp file first, then get renamed, so a crash never corrupts saved data.
- Every file carries a `schemaVersion`. A small migration step upgrades older files on load.
- The game in progress is saved when the app goes to the background and deleted when the game ends. A phone call or an app kill never loses a run.
- A "Reset stats" button in settings asks for confirmation first.

## Screens, animation and audio

The pop has to feel great: it is the whole reward loop. A full turn should animate in about 400 ms and never block a fast player.

**Screens**

| Screen | Contents |
| --- | --- |
| Home | Play (or Resume), best score, links to Stats, Themes, Settings |
| Game | Board, next-row preview under it, score set vertically on the right, turn count, pause button, empty power-up column |
| Pause | Resume, restart, quit to home |
| Game over | Score, turns survived, "New best!" badge, play again |
| Stats | Everything from the stats table, top 10 list |
| Themes | Grid of themes, each with a live mini-board |
| Settings | Sound, haptics, tile symbols, reset stats |

The board fills the screen's height. Tile size is the smaller of the available width ÷ 4 and the available height ÷ 21 (20 rows plus the preview).

**Turn animation**

1. **Pop**: each popped tile stays a full-size square and launches off the board with a random upward kick, sideways drift and spin, then falls under gravity until it leaves the screen (usually under a second). Launches run as a wave outward from the tapped tile, about 15 ms between steps. Flying tiles never block input.
2. **Fall** (about 120 ms, ease-in, starting about 70 ms after the last launch): tiles above drop into the gaps.
3. **Rise** (about 120 ms, ease-out): the preview row slides up into row 0 and the whole board lifts by one.
4. **Score**: the counter ticks up with a short scale bump.

If the player taps again mid-animation, the current animation jumps to its end and the new turn starts at once. The engine is already finished, so animations are only visual.

**Audio and haptics**

- One short, dry pop sound per tile in the wave. Pitch rises a little with island size, so big clears sound bigger.
- A low thud for game over, and a soft chime when a new colour unlocks.
- A light haptic tap on every pop wave and a heavier one for islands of 8+ tiles.
- No music in v1. Sound and haptics each have an on/off switch, and the game respects the phone's silent mode.

## Testing

The engine is pure Dart with seeded randomness, so most of the game can be tested without a phone.

| Layer | What is tested | How |
| --- | --- | --- |
| Engine unit tests | Flood fill (single tile, L-shapes, full columns, no diagonals), gravity, row push, overflow at exactly 20 vs 21, colour ramp thresholds, scoring | `dart test` |
| Property tests | Tile count invariant; columns never have gaps; no column ever exceeds 20 on a live board; every tile has a colour within the active range | Thousands of random seeded games |
| Replay tests | A fixed seed plus a list of taps always gives the same final score and board | Stored replay files |
| Persistence tests | Save, load and migrate stats and the game in progress; corrupted file falls back safely | Unit tests on temp folders |
| Widget and golden tests | Board renders correctly in every theme; preview row matches the engine | `flutter test` with golden images |
| On-device checks | 60 fps during big pops, audio latency, haptics, resume after the app is killed | A small iPhone, a large iPhone, a low-end and a mid-range Android |

A debug menu (debug builds only) can set the seed, jump to a turn number, and fill the board to test game over quickly.

## Milestones and open questions

Build in five milestones. Each one ends with something playable or testable. The engine comes first and is fully tested before any polish.

1. **Engine**: data model, turn pipeline, colour ramp, seeded rows, scoring, plus the full unit, property and replay test suite. No UI.
2. **Playable board**: game screen with the board, preview row, score and game over, using plain colours and no animation. Playtest the ramp thresholds here.
3. **Feel**: pop, fall and rise animations; particles; sound; haptics; interruptible animations.
4. **Meta**: themes, stats, settings, saving the game in progress, Home, Stats and Themes screens.
5. **Ship**: app icons, splash screens, store listings, privacy labels (no data collected), TestFlight and Play internal testing, then release.

**Open questions**

- [ ] Should single-tile islands be poppable, or only islands of 2+? This doc assumes any size can be popped.
- [ ] How many rows should a game start with? This doc assumes 6.
- [ ] Should colours unlock by turn (assumed) or by score?
- [ ] Should the preview show 1 row, or 2–3 rows as a setting?
- [ ] Free with no ads, paid, or free with a later "remove ads" option?
- [ ] What is the final name? "Island Pop" is a working title, and store search should be checked first.
