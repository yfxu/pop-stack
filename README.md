# Pop Stack

A small puzzle game for phones. Tap a tile to pop every connected tile of
the same colour. After each tap a new row rises from the bottom. Keep the
stack below the line for as long as you can. There is no timer: you play
turn by turn.

Built with Flutter. The game engine (`lib/engine/`) is pure Dart.

## Development

```sh
flutter pub get
flutter test                       # unit, widget and golden tests
flutter test --update-goldens test/golden
dart run tool/simulate.dart        # balance bots
dart run tool/palette_report.dart  # theme colour checks
flutter run
```
