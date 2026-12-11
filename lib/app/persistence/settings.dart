import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Player settings, saved with shared_preferences.
class Settings extends ChangeNotifier {
  Settings._(this._prefs);

  static Future<Settings> load() async =>
      Settings._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  static const _theme = 'themeId',
      _sound = 'soundOn',
      _haptics = 'hapticsOn',
      _symbols = 'tileSymbols',
      _popSound = 'popSound';

  String? get themeId => _prefs.getString(_theme);
  set themeId(String? id) => _set(
    () => id == null ? _prefs.remove(_theme) : _prefs.setString(_theme, id),
  );

  bool get soundOn => _prefs.getBool(_sound) ?? true;
  set soundOn(bool v) => _set(() => _prefs.setBool(_sound, v));

  bool get hapticsOn => _prefs.getBool(_haptics) ?? true;
  set hapticsOn(bool v) => _set(() => _prefs.setBool(_haptics, v));

  /// Draw a small symbol on each tile colour (colour-blind aid).
  bool get tileSymbols => _prefs.getBool(_symbols) ?? false;
  set tileSymbols(bool v) => _set(() => _prefs.setBool(_symbols, v));

  /// Id of the chosen pop sound (see PopSound); null means Classic.
  String? get popSound => _prefs.getString(_popSound);
  set popSound(String? id) => _set(
    () =>
        id == null ? _prefs.remove(_popSound) : _prefs.setString(_popSound, id),
  );

  void _set(Future<bool> Function() write) {
    write(); // the in-memory cache updates immediately
    notifyListeners();
  }
}
