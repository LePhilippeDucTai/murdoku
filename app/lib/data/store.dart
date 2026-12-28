import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/progress.dart';
import '../model/puzzle.dart';

/// The cases, the player's saves and the settings. One instance for the whole app.
class Store extends ChangeNotifier {
  Store(this._prefs, this.puzzles);

  static Future<Store> load() async {
    final prefs = await SharedPreferences.getInstance();
    final source = await rootBundle.loadString('assets/puzzles.json');
    return Store(prefs, Puzzle.listFromJson(source));
  }

  final SharedPreferences _prefs;
  final List<Puzzle> puzzles;
  final Map<int, CaseProgress> _cache = {};

  CaseProgress progressOf(Puzzle z) {
    return _cache[z.id] ??=
        (CaseProgress.decode(_prefs.getString('case.${z.id}')) ??
              CaseProgress())
          ..matchClues(z.clues.map((c) => c.text));
  }

  /// Writes the save of [z]. [quiet] skips telling the listeners, for changes that only matter
  /// to the screen that made them, such as the clock.
  void saveProgress(Puzzle z, {bool quiet = false}) {
    _prefs.setString('case.${z.id}', progressOf(z).encode());
    if (!quiet) notifyListeners();
  }

  void resetProgress(Puzzle z) {
    _cache.remove(z.id);
    _prefs.remove('case.${z.id}');
    notifyListeners();
  }

  void resetEverything() {
    for (final z in puzzles) {
      _prefs.remove('case.${z.id}');
    }
    _cache.clear();
    _prefs.remove('lastCase');
    notifyListeners();
  }

  int get solvedCount => puzzles.where((z) => progressOf(z).solved).length;

  /// The case to offer on the home screen: the last one opened if it is unfinished, otherwise
  /// the first unsolved one. Null once everything is solved.
  Puzzle? get nextCase {
    final last = _prefs.getInt('lastCase');
    for (final z in puzzles) {
      if (z.id == last && !progressOf(z).solved) return z;
    }
    for (final z in puzzles) {
      if (!progressOf(z).solved) return z;
    }
    return null;
  }

  set lastCase(Puzzle z) => _prefs.setInt('lastCase', z.id);

  bool get seenRules => _prefs.getBool('seenRules') ?? false;
  void markRulesSeen() => _prefs.setBool('seenRules', true);

  bool get haptics => _prefs.getBool('haptics') ?? true;
  set haptics(bool on) {
    _prefs.setBool('haptics', on);
    notifyListeners();
  }

  /// Dims the rows and columns that already hold someone.
  bool get shading => _prefs.getBool('shading') ?? true;
  set shading(bool on) {
    _prefs.setBool('shading', on);
    notifyListeners();
  }

  bool get showClock => _prefs.getBool('clock') ?? true;
  set showClock(bool on) {
    _prefs.setBool('clock', on);
    notifyListeners();
  }

  // Touch feedback, silent when the player turned it off.
  void tick() => haptics ? HapticFeedback.selectionClick() : null;
  void tap() => haptics ? HapticFeedback.lightImpact() : null;
  void thud() => haptics ? HapticFeedback.mediumImpact() : null;
  void slam() => haptics ? HapticFeedback.heavyImpact() : null;
  void buzz() => haptics ? HapticFeedback.vibrate() : null;
}
