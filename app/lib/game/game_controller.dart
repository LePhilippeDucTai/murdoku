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

/// What a touch on the plan does instead of placing someone.
enum PlanTool { cross, note }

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

  /// The tool in hand, or null when a tap places people.
  PlanTool? tool;
  bool get crossing => tool == PlanTool.cross;
  bool get noting => tool == PlanTool.note;

  /// Cell whose candidates are being noted: while it is set, a tap on someone in the tray adds
  /// them to it or takes them off.
  int? notedCell;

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

  /// The notes worth showing: a cell that is taken and a person who is placed have none. They
  /// are kept all the same, and come back when that person leaves the plan.
  Map<int, List<int>> get openNotes {
    final taken = positions.values.toSet();
    return {
      for (final e in progress.notes.entries)
        if (!taken.contains(e.key) &&
            e.value.any((p) => !positions.containsKey(p)))
          e.key: [
            for (final p in e.value)
              if (!positions.containsKey(p)) p,
          ]..sort(),
    };
  }

  bool isNoted(int cell, int person) =>
      progress.notes[cell]?.contains(person) ?? false;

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
    if (noting && person != null) {
      _selectForNotes(person);
      return;
    }
    selected = selected == person ? null : person;
    if (selected != null) tool = null;
    store.tick();
    notifyListeners();
  }

  void toggleTool(PlanTool picked) {
    if (solved) return;
    tool = tool == picked ? null : picked;
    notedCell = null;
    message = null;
    if (crossing) selected = null;
    if (noting) {
      // Someone who is already on the plan has no candidate cells left to note.
      if (positions.containsKey(selected)) selected = null;
      _adviseNotes();
    }
    store.tick();
    notifyListeners();
  }

  /// Notes can be taken from either end: a cell then the people who may have stood there, or a
  /// person then the cells where they may have stood.
  void _selectForNotes(int person) {
    final cell = notedCell;
    if (positions.containsKey(person)) {
      _say(
        '${puzzle.people[person].firstName} est d\u00e9j\u00e0 sur le plan.',
      );
      notifyListeners();
    } else if (cell != null) {
      setNote(cell, person, !isNoted(cell, person), remember: true);
    } else {
      selected = selected == person ? null : person;
      _adviseNotes();
      store.tick();
      notifyListeners();
    }
  }

  void _tapForNotes(int cell) {
    final occupant = personAt(cell);
    final person = selected;
    if (occupant != null) {
      _say(
        '${puzzle.people[occupant].firstName} occupe d\u00e9j\u00e0 cette case.',
      );
      notifyListeners();
    } else if (puzzle.isBlocked(cell)) {
      _refuse(cell);
    } else if (person != null) {
      setNote(cell, person, !isNoted(cell, person), remember: true);
    } else {
      notedCell = notedCell == cell ? null : cell;
      _adviseNotes();
      store.tick();
      notifyListeners();
    }
  }

  void _adviseNotes() {
    final cell = notedCell, person = selected;
    _say(
      cell != null
          ? 'Qui a pu se tenir en ${puzzle.cellName(cell)}\u00a0?'
          : person != null
          ? 'O\u00f9 ${puzzle.people[person].firstName} a-t-${puzzle.people[person].feminine ? 'elle' : 'il'} pu se tenir\u00a0?'
          : 'Touchez une case, puis les personnes qui ont pu s\u2019y tenir.',
    );
  }

  void tapCell(int cell) {
    if (solved) return;
    if (noting) {
      _tapForNotes(cell);
      return;
    }
    final occupant = personAt(cell);
    if (crossing) {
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
    if (puzzle.isBlocked(cell)) {
      _refuse(cell);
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

  /// Says why nobody can stand on [cell].
  void _refuse(int cell) {
    refusedCell = cell;
    refusals++;
    _say(
      'Impossible de se tenir sur ${_withArticle(puzzle.furniture[cell]!)}.',
      Tone.bad,
    );
    store.buzz();
    notifyListeners();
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
  /// cells in one stroke: the stroke is a single step to undo, recorded by [beginStroke].
  /// A crossed cell holds nobody, so it loses its notes.
  void setMark(int cell, bool on, {bool remember = false}) {
    if (solved || personAt(cell) != null || puzzle.isBlocked(cell)) return;
    if (progress.marks.contains(cell) == on) return;
    if (remember) progress.remember();
    on ? progress.marks.add(cell) : progress.marks.remove(cell);
    if (on) progress.notes.remove(cell);
    message = null;
    store.tick();
    _commit();
  }

  /// Notes that [person] may have stood on [cell], or takes the note back. [remember] is as in
  /// [setMark]. A cell where someone may stand is no longer crossed out.
  void setNote(int cell, int person, bool on, {bool remember = false}) {
    if (solved || personAt(cell) != null || puzzle.isBlocked(cell)) return;
    if (positions.containsKey(person) || isNoted(cell, person) == on) return;
    if (remember) progress.remember();
    final notes = progress.notes;
    if (on) {
      (notes[cell] ??= {}).add(person);
      progress.marks.remove(cell);
    } else {
      notes[cell]!.remove(person);
      if (notes[cell]!.isEmpty) notes.remove(cell);
    }
    _adviseNotes();
    store.tick();
    _commit();
  }

  void beginStroke() => progress.remember();

  void undo() {
    if (solved || !progress.undo()) return;
    wrongPeople = {};
    message = null;
    if (noting) {
      _adviseNotes();
    } else {
      selected = null;
    }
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
    tool = null;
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
    tool = null;
    notedCell = null;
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
    if (noting) {
      // A move made meanwhile may have settled what was being noted.
      if (notedCell != null && personAt(notedCell!) != null) notedCell = null;
      if (positions.containsKey(selected)) selected = null;
      if (allPlaced) tool = null;
    }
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
