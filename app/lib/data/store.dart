import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../generator/generator.dart';
import '../model/progress.dart';
import '../model/puzzle.dart';

/// The cases, the player's saves and the settings. One instance for the whole app.
class Store extends ChangeNotifier {
  Store(this._prefs, this.puzzles, {this.inventor = inventInBackground})
    : _invented = _readInvented(_prefs);

  static Future<Store> load() async {
    final prefs = await SharedPreferences.getInstance();
    final source = await rootBundle.loadString('assets/puzzles.json');
    mendInvented(prefs);
    return Store(prefs, Puzzle.listFromJson(source));
  }

  final SharedPreferences _prefs;

  /// The cases that come with the app.
  final List<Puzzle> puzzles;

  final Inventor inventor;

  /// The cases invented on this device, newest first.
  List<Puzzle> get invented => List.unmodifiable(_invented);
  final List<Puzzle> _invented;

  /// Invented cases take their numbers from here on.
  static const _firstInvented = 1001;

  /// How many invented cases the home screen remembers. Those in progress are always kept.
  static const _remembered = 10;

  static List<Puzzle> _readInvented(SharedPreferences prefs) {
    final source = prefs.getString('invented');
    if (source == null) return [];
    try {
      return Puzzle.listFromJson(source);
    } on Object {
      // As for the saves: written by another version, and unreadable.
      return [];
    }
  }

  /// The first invented cases counted on the rule about the victim to leave a single solution.
  /// Gives those still to be solved the statements they lacked, once and for all.
  @visibleForTesting
  static void mendInvented(SharedPreferences prefs) {
    if (prefs.getBool('inventedMended') ?? false) return;
    final cases = _readInvented(prefs);
    if (cases.isNotEmpty) {
      final generator = CaseGenerator(Random());
      final mended = [
        for (final z in cases)
          CaseProgress.decode(prefs.getString('case.${z.id}'))?.solved ?? false
              ? z
              : generator.mend(z),
      ];
      prefs.setString('invented', jsonEncode(mended));
    }
    prefs.setBool('inventedMended', true);
  }

  bool isInvented(Puzzle z) => z.id >= _firstInvented;

  /// Invents a case and keeps it. It takes the place of those that were never started, and of
  /// the oldest solved ones when there are many.
  Future<Puzzle> invent(Level level) async {
    final id = _prefs.getInt('nextInvented') ?? _firstInvented;
    _prefs.setInt('nextInvented', id + 1);
    final z = await inventor(level, id, {
      for (final z in [...puzzles, ..._invented]) z.people[z.victim].lastName,
    });
    final kept = [
      for (final old in _invented)
        if (progressOf(old).started) old,
    ];
    for (final old in kept.reversed.toList()) {
      if (kept.length < _remembered) break;
      if (progressOf(old).solved) kept.remove(old);
    }
    for (final old in _invented) {
      if (!kept.contains(old)) _forget(old);
    }
    _invented
      ..clear()
      ..add(z)
      ..addAll(kept);
    _prefs.setString('invented', jsonEncode(_invented));
    notifyListeners();
    return z;
  }

  void _forget(Puzzle z) {
    _cache.remove(z.id);
    _prefs.remove('case.${z.id}');
  }

  /// How many invented cases were solved, including those no longer remembered.
  int get inventedSolved => _prefs.getInt('inventedSolved') ?? 0;

  /// To be called when a case has just been solved.
  void countSolved(Puzzle z) {
    if (isInvented(z)) _prefs.setInt('inventedSolved', inventedSolved + 1);
  }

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
    // The screen of a case that has just been forgotten saves one last time as it closes.
    if (isInvented(z) && !_invented.contains(z)) return;
    _prefs.setString('case.${z.id}', progressOf(z).encode());
    if (!quiet) notifyListeners();
  }

  void resetProgress(Puzzle z) {
    if (isInvented(z) && progressOf(z).solved) {
      _prefs.setInt('inventedSolved', inventedSolved - 1);
    }
    _forget(z);
    notifyListeners();
  }

  void resetEverything() {
    [...puzzles, ..._invented].forEach(_forget);
    _invented.clear();
    _prefs
      ..remove('invented')
      ..remove('inventedSolved');
    _prefs.remove('lastCase');
    notifyListeners();
  }

  int get solvedCount => puzzles.where((z) => progressOf(z).solved).length;

  /// The case to offer on the home screen: the last one opened if it is unfinished, otherwise
  /// the first unsolved one, those that come with the app before the invented ones. Null once
  /// everything is solved.
  Puzzle? get nextCase {
    final last = _prefs.getInt('lastCase');
    final all = [...puzzles, ..._invented];
    for (final z in all) {
      if (z.id == last && !progressOf(z).solved) return z;
    }
    for (final z in all) {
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
