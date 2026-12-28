import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/store.dart';
import '../model/progress.dart';
import '../model/puzzle.dart';
import '../model/rules.dart';

enum Tone { neutral, good, bad }

class GameMessage {
  const GameMessage(this.text, [this.tone = Tone.neutral]);
  final String text;
  final Tone tone;
}

/// The state of the case being played and every move the player can make on it.
class GameController extends ChangeNotifier {
  GameController(this.store, this.puzzle, {Random? random})
    : _random = random ?? Random(),
      progress = store.progressOf(puzzle) {
    clock.value = progress.seconds;
  }

  final Store store;
  final Puzzle puzzle;
  final Random _random;
  CaseProgress progress;

  /// Elapsed seconds, apart from the rest of the state so that a tick repaints only the clock.
  final ValueNotifier<int> clock = ValueNotifier(0);

  /// Person picked in the tray, to be placed by the next tap on the plan.
  int? selected;

  /// When on, a tap crosses a cell out instead of placing someone.
  bool markMode = false;

  /// Clue whose allowed cells are shown on the plan.
  int? focusedClue;

  /// People a check found in the wrong place, until the next move.
  Set<int> wrongPeople = {};

  /// Cell the player just tried to use and cannot, for the refusal animation.
  int? refusedCell;
  int refusals = 0;

  GameMessage? message;

  Map<int, int> get positions => progress.positions;
  bool get solved => progress.solved;
  bool get allPlaced => positions.length == puzzle.n;
  bool get canUndo => progress.history.isNotEmpty && !solved;

  int? personAt(int cell) {
    for (final e in positions.entries) {
      if (e.value == cell) return e.key;
    }
    return null;
  }

  Set<int> get conflicts => peopleInConflict(puzzle, positions);

  /// The cells of each two people who share a row or a column.
  List<(int, int)> get clashes => [
    for (final (a, b) in clashingPairs(puzzle, positions))
      (positions[a]!, positions[b]!),
  ];

  /// Free cells that share a row or a column with someone, when the visual aid is on.
  Set<int> get shadedCells {
    // Once everyone is placed every row is taken: shading would only darken the whole plan.
    if (!store.shading || allPlaced) return const {};
    final taken = positions.values.toSet();
    final rows = {for (final c in taken) puzzle.rowOf(c)};
    final cols = {for (final c in taken) puzzle.colOf(c)};
    return {
      for (var c = 0; c < puzzle.cellCount; c++)
        if (!taken.contains(c) &&
            (rows.contains(puzzle.rowOf(c)) || cols.contains(puzzle.colOf(c))))
          c,
    };
  }

  /// Cells allowed by the focused clue, or null when no clue is focused or it cannot be drawn.
  Set<int>? get highlightedCells {
    final k = focusedClue;
    return k == null
        ? null
        : cellsAllowedBy(puzzle, puzzle.clues[k], positions);
  }

  void select(int? person) {
    if (solved) return;
    selected = selected == person ? null : person;
    if (selected != null) markMode = false;
    store.tick();
    notifyListeners();
  }

  void toggleMarkMode() {
    if (solved) return;
    markMode = !markMode;
    if (markMode) selected = null;
    store.tick();
    notifyListeners();
  }

  void tapCell(int cell) {
    if (solved) return;
    final occupant = personAt(cell);
    if (markMode) {
      if (occupant == null) {
        setMark(cell, !progress.marks.contains(cell), remember: true);
      }
      return;
    }
    if (occupant != null) {
      if (occupant == selected) {
        remove(occupant);
      } else {
        selected = occupant;
        message = null;
        store.tick();
        notifyListeners();
      }
      return;
    }
    if (selected == null) {
      _say('Choisissez d\u2019abord une personne.');
      notifyListeners();
      return;
    }
    place(selected!, cell);
  }

  /// Crosses out an empty cell, or sends the person standing there back to the tray.
  void longPressCell(int cell) {
    if (solved) return;
    final occupant = personAt(cell);
    if (occupant != null) {
      remove(occupant);
    } else if (!puzzle.isBlocked(cell)) {
      setMark(cell, !progress.marks.contains(cell), remember: true);
    }
  }

  /// Puts [person] on [cell]. Whoever stood there takes the cell [person] came from, or goes
  /// back to the tray. Returns false when nobody can stand on [cell].
  bool place(int person, int cell) {
    if (solved) return false;
    final blocker = puzzle.furniture[cell];
    if (blocker != null && blocker.blocking) {
      refusedCell = cell;
      refusals++;
      _say('Impossible de se tenir sur ${_withArticle(blocker)}.', Tone.bad);
      store.buzz();
      notifyListeners();
      return false;
    }
    final from = positions[person];
    if (from == cell) return true;
    progress.remember();
    final occupant = personAt(cell);
    if (occupant != null) {
      if (from != null) {
        positions[occupant] = from;
      } else {
        positions.remove(occupant);
      }
    }
    positions[person] = cell;
    progress.marks.remove(cell);
    selected = null;
    wrongPeople = {};
    message = null;
    if (conflicts.contains(person)) {
      _say(
        'Deux personnes ne peuvent pas partager une ligne ou une colonne.',
        Tone.bad,
      );
      store.buzz();
    } else {
      store.thud();
    }
    _commit();
    return true;
  }

  void remove(int person) {
    if (solved || !positions.containsKey(person)) return;
    progress.remember();
    positions.remove(person);
    selected = null;
    wrongPeople = {};
    message = null;
    store.tap();
    _commit();
  }

  /// Sets or clears the cross on [cell]. [remember] is false while a finger paints several
  /// cells in one stroke: the stroke is a single step to undo, recorded by [beginMarkStroke].
  void setMark(int cell, bool on, {bool remember = false}) {
    if (solved || personAt(cell) != null || puzzle.isBlocked(cell)) return;
    if (progress.marks.contains(cell) == on) return;
    if (remember) progress.remember();
    on ? progress.marks.add(cell) : progress.marks.remove(cell);
    message = null;
    store.tick();
    _commit();
  }

  void beginMarkStroke() => progress.remember();

  void undo() {
    if (solved || !progress.undo()) return;
    wrongPeople = {};
    selected = null;
    message = null;
    store.tap();
    _commit();
  }

  /// Compares the plan with the solution. Returns true when everyone is in the right place:
  /// the player may then name the murderer.
  bool check() {
    if (solved) return false;
    progress.checks++;
    final wrong = {
      for (final e in positions.entries)
        if (puzzle.solution[e.key] != e.value) e.key,
    };
    final placed = positions.length;
    if (wrong.isEmpty && allPlaced) {
      message = null;
      _commit();
      return true;
    }
    wrongPeople = wrong;
    if (wrong.isNotEmpty) {
      _say(
        wrong.length == 1
            ? 'Une personne est mal plac\u00e9e.'
            : '${wrong.length} personnes sont mal plac\u00e9es.',
        Tone.bad,
      );
      store.buzz();
    } else if (placed == 0) {
      _say('Placez quelqu\u2019un avant de v\u00e9rifier.');
    } else {
      _say(
        'Rien d\u2019incoh\u00e9rent pour l\u2019instant ($placed sur ${puzzle.n}).',
        Tone.good,
      );
      store.tap();
    }
    _commit();
    return false;
  }

  /// Takes back a wrongly placed person if there is one, otherwise reveals where someone is.
  void hint() {
    if (solved) return;
    final wrong = [
      for (final e in positions.entries)
        if (puzzle.solution[e.key] != e.value) e.key,
    ];
    if (wrong.isNotEmpty) {
      final p = wrong.first;
      progress.remember();
      positions.remove(p);
      progress.hints++;
      final person = puzzle.people[p];
      _say(
        '${person.firstName} n\u2019\u00e9tait pas l\u00e0\u00a0: ${person.feminine ? 'elle' : 'il'} retourne en bas.',
      );
    } else {
      final todo = [
        for (var p = 0; p < puzzle.n; p++)
          if (!positions.containsKey(p)) p,
      ];
      if (todo.isEmpty) {
        _say(
          'Tout le monde est \u00e0 sa place\u00a0: v\u00e9rifiez pour conclure.',
          Tone.good,
        );
        notifyListeners();
        return;
      }
      // The victim is revealed last: finding who shared the room is the point of the game.
      final suspects = todo.where((p) => p != puzzle.victim).toList();
      final pool = suspects.isEmpty ? todo : suspects;
      final p = pool[_random.nextInt(pool.length)];
      final cell = puzzle.solution[p];
      progress.remember();
      positions[p] = cell;
      progress.marks.remove(cell);
      progress.hints++;
      _say(
        '${puzzle.people[p].firstName} se trouvait en ${puzzle.cellName(cell)}.',
      );
    }
    wrongPeople = {};
    selected = null;
    store.thud();
    _commit();
  }

  /// Names [person] as the murderer. Only offered once the plan is right.
  bool accuse(int person) {
    if (person != puzzle.murderer) {
      store.buzz();
      return false;
    }
    progress.solved = true;
    selected = null;
    markMode = false;
    focusedClue = null;
    message = null;
    _commit();
    return true;
  }

  void reset() {
    store.resetProgress(puzzle);
    progress = store.progressOf(puzzle);
    clock.value = 0;
    selected = null;
    markMode = false;
    focusedClue = null;
    wrongPeople = {};
    message = null;
    notifyListeners();
  }

  void toggleStruck(int clue) {
    progress.struck.contains(clue)
        ? progress.struck.remove(clue)
        : progress.struck.add(clue);
    if (focusedClue == clue) focusedClue = null;
    store.tick();
    _commit();
  }

  void focusClue(int clue) {
    focusedClue = focusedClue == clue ? null : clue;
    message = null;
    if (focusedClue != null && highlightedCells == null) {
      // Only a statement about two people cannot be drawn, for want of exactly one of them.
      final c = puzzle.clues[clue];
      _say(
        positions.containsKey(c.p)
            ? 'Les deux personnes sont d\u00e9j\u00e0 sur le plan.'
            : 'Placez d\u2019abord ${puzzle.people[c.p].firstName} ou '
                  '${puzzle.people[c.q!].firstName} pour le voir sur le plan.',
      );
    }
    store.tick();
    notifyListeners();
  }

  void clearFocus() {
    if (focusedClue == null) return;
    focusedClue = null;
    notifyListeners();
  }

  /// Called once a second while the case is on screen.
  void addSecond() {
    if (solved) return;
    progress.seconds++;
    clock.value = progress.seconds;
    if (progress.seconds % 5 == 0) store.saveProgress(puzzle, quiet: true);
  }

  void saveNow() => store.saveProgress(puzzle, quiet: true);

  void _say(String text, [Tone tone = Tone.neutral]) =>
      message = GameMessage(text, tone);

  void _commit() {
    store.saveProgress(puzzle);
    notifyListeners();
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }
}

String _withArticle(Furniture f) => switch (f) {
  Furniture.table => 'une table',
  Furniture.plant => 'une plante',
  Furniture.shelf => 'une \u00e9tag\u00e8re',
  Furniture.piano => 'un piano',
  Furniture.chair => 'une chaise',
  Furniture.bed => 'un lit',
  Furniture.rug => 'un tapis',
};
