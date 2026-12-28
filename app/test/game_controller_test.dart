import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sans_alibi/data/store.dart';
import 'package:sans_alibi/game/game_controller.dart';
import 'package:sans_alibi/model/progress.dart';
import 'package:sans_alibi/model/puzzle.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final puzzles = Puzzle.listFromJson(
    File('assets/puzzles.json').readAsStringSync(),
  );
  final z = puzzles.first;
  late Store store;
  late GameController game;

  /// A free cell where [person] does not belong.
  int wrongCellFor(int person) {
    return [
      for (var c = 0; c < z.cellCount; c++)
        if (!z.isBlocked(c) && !z.solution.contains(c)) c,
    ].first;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = Store(await SharedPreferences.getInstance(), puzzles);
    game = GameController(store, z, random: Random(1));
  });

  test('a tap places the selected person, a second tap on them picks them up again', () {
    game.select(1);
    game.tapCell(z.solution[1]);
    expect(game.positions, {1: z.solution[1]});
    expect(game.selected, isNull, reason: 'placing someone ends the selection');

    game.tapCell(z.solution[1]);
    expect(game.selected, 1, reason: 'tapping a placed person selects them');
    game.tapCell(z.solution[1]);
    expect(
      game.positions,
      isEmpty,
      reason: 'tapping them again sends them back',
    );
  });

  test('tapping the plan with nobody selected asks to pick someone', () {
    game.tapCell(z.solution[0]);
    expect(game.positions, isEmpty);
    expect(game.message, isNotNull);
  });

  test('nobody can stand on blocking furniture', () {
    final blocked = [
      for (var c = 0; c < z.cellCount; c++)
        if (z.isBlocked(c)) c,
    ].first;
    expect(game.place(0, blocked), isFalse);
    expect(game.positions, isEmpty);
    expect(game.refusedCell, blocked);
    expect(game.message!.tone, Tone.bad);
  });

  test('dropping someone on an occupied cell swaps the two', () {
    game.place(0, z.solution[0]);
    game.place(1, z.solution[1]);
    game.place(0, z.solution[1]);
    expect(game.positions, {0: z.solution[1], 1: z.solution[0]});

    // Coming from the tray, the newcomer sends the occupant back.
    game.place(2, z.solution[1]);
    expect(game.positions, {2: z.solution[1], 1: z.solution[0]});
  });

  test(
    'a statement about two people says whom to place before it can be drawn',
    () {
      final z = puzzles.firstWhere((z) => z.clues.any((c) => c.q != null));
      final game = GameController(store, z);
      final k = z.clues.indexWhere((c) => c.q != null);
      final clue = z.clues[k];

      game.focusClue(k);
      expect(game.highlightedCells, isNull);
      expect(game.message!.text, contains(z.people[clue.p].firstName));
      expect(game.message!.text, contains(z.people[clue.q!].firstName));
      game.focusClue(k);
      expect(game.message, isNull, reason: 'the advice leaves with the focus');

      game.place(clue.p, z.solution[clue.p]);
      game.focusClue(k);
      expect(game.highlightedCells, isNotNull);
      expect(game.message, isNull);
    },
  );

  test('a clash links the cells of the two people', () {
    final row = [
      for (var c = 0; c < z.n; c++)
        if (!z.isBlocked(c)) c,
    ];
    game.place(0, row[0]);
    expect(game.clashes, isEmpty);
    game.place(1, row[1]);
    expect(game.clashes, [(row[0], row[1])]);
  });

  test('two people on a row are flagged', () {
    final row = [
      for (var c = 0; c < z.n; c++)
        if (!z.isBlocked(c)) c,
    ];
    game.place(0, row[0]);
    game.place(1, row[1]);
    expect(game.conflicts, {0, 1});
    expect(game.message!.tone, Tone.bad);
  });

  test('undo walks back through moves and crosses', () {
    game.place(0, z.solution[0]);
    game.longPressCell(wrongCellFor(0));
    expect(game.progress.marks, hasLength(1));
    game.undo();
    expect(game.progress.marks, isEmpty);
    expect(game.positions, {0: z.solution[0]});
    game.undo();
    expect(game.positions, isEmpty);
    expect(game.canUndo, isFalse);
  });

  test('a stroke of crosses is undone in one step', () {
    final free = [
      for (var c = 0; c < z.cellCount; c++)
        if (!z.isBlocked(c)) c,
    ].take(3).toList();
    game.beginStroke();
    for (final c in free) {
      game.setMark(c, true);
    }
    expect(game.progress.marks, free.toSet());
    game.undo();
    expect(game.progress.marks, isEmpty);
  });

  test('placing someone clears the cross under them', () {
    game.longPressCell(z.solution[0]);
    expect(game.progress.marks, {z.solution[0]});
    game.place(0, z.solution[0]);
    expect(game.progress.marks, isEmpty);
  });

  test('a check counts the misplaced people and points at them', () {
    expect(game.check(), isFalse);
    game.place(0, z.solution[0]);
    expect(game.check(), isFalse);
    expect(game.message!.tone, Tone.good);

    game.place(1, wrongCellFor(1));
    expect(game.check(), isFalse);
    expect(game.wrongPeople, {1});
    expect(game.message!.tone, Tone.bad);
    expect(game.progress.checks, 3);
  });

  test('a hint first takes back a mistake, then reveals someone other than the victim', () {
    game.place(1, wrongCellFor(1));
    game.hint();
    expect(game.positions, isEmpty);

    game.hint();
    expect(game.positions, hasLength(1));
    final revealed = game.positions.keys.single;
    expect(revealed, isNot(z.victim));
    expect(game.positions[revealed], z.solution[revealed]);
    expect(game.progress.hints, 2);
  });

  test('the case closes only on the right accusation, and stays closed', () {
    for (var p = 0; p < z.n; p++) {
      game.place(p, z.solution[p]);
    }
    expect(game.check(), isTrue);
    final innocent = [
      for (var p = 0; p < z.n; p++)
        if (p != z.victim && p != z.murderer) p,
    ].first;
    expect(game.accuse(innocent), isFalse);
    expect(game.solved, isFalse);
    expect(game.accuse(z.murderer), isTrue);
    expect(game.solved, isTrue);

    game.remove(0);
    game.tapCell(0);
    expect(
      game.positions,
      hasLength(z.n),
      reason: 'a closed case can no longer be changed',
    );
  });

  test('progress survives a restart of the app', () async {
    game.place(0, z.solution[0]);
    game.longPressCell(wrongCellFor(0));
    game.toggleStruck(0);
    game.addSecond();
    game.saveNow();

    final reopened = Store(
      await SharedPreferences.getInstance(),
      puzzles,
    ).progressOf(z);
    expect(reopened.positions, {0: z.solution[0]});
    expect(reopened.marks, hasLength(1));
    expect(reopened.struck, {0});
    expect(reopened.seconds, 1);
    expect(reopened.history, hasLength(2));
  });

  test('new clues for a case release the struck ones and keep the board', () {
    final save = CaseProgress()
      ..positions = {0: z.solution[0]}
      ..struck = {0, 2}
      ..matchClues(['Clues of an earlier version.']);
    // matchClues has just dropped them: strike them again, as the player had.
    save.struck = {0, 2};

    final updated = CaseProgress.decode(save.encode())!
      ..matchClues(z.clues.map((c) => c.text));
    expect(updated.struck, isEmpty);
    expect(updated.positions, {0: z.solution[0]});
  });

  group('notes', () {
    late List<int> free;
    setUp(() {
      free = [
        for (var c = 0; c < z.cellCount; c++)
          if (!z.isBlocked(c)) c,
      ];
      game.toggleTool(PlanTool.note);
    });

    test('a cell takes several candidates, picked in the tray', () {
      game.tapCell(free[0]);
      game.select(1);
      game.select(0);
      expect(game.openNotes, {
        free[0]: [0, 1],
      });
      expect(game.positions, isEmpty, reason: 'a note places nobody');
      game.select(1);
      expect(game.openNotes, {
        free[0]: [0],
      });
      game.select(0);
      expect(game.progress.notes, isEmpty);
    });

    test('a person can be noted on several cells', () {
      game.select(2);
      game.tapCell(free[0]);
      game.tapCell(free[1]);
      expect(game.selected, 2, reason: 'the person stays in hand');
      expect(game.openNotes, {
        free[0]: [2],
        free[1]: [2],
      });
    });

    test('undo takes notes back one by one', () {
      game.tapCell(free[0]);
      game.select(0);
      game.select(1);
      game.undo();
      expect(game.openNotes, {
        free[0]: [0],
      });
      expect(game.notedCell, free[0], reason: 'the cell stays open');
      game.undo();
      expect(game.openNotes, isEmpty);
    });

    test('a cross and notes exclude each other', () {
      game.tapCell(free[0]);
      game.select(0);
      game.longPressCell(free[0]);
      expect(game.progress.marks, {free[0]});
      expect(game.progress.notes, isEmpty);
      game.select(0);
      expect(game.progress.marks, isEmpty);
      expect(game.isNoted(free[0], 0), isTrue);
    });

    test('notes hide while their person is placed, then come back', () {
      game.select(0);
      game.tapCell(free[0]);
      game.tapCell(free[1]);
      game.select(0);
      game.select(1);
      game.tapCell(free[1]);
      game.toggleTool(PlanTool.note);
      game.place(0, free[0]);
      expect(game.openNotes, {
        free[1]: [1],
      });
      game.remove(0);
      expect(game.openNotes, {
        free[0]: [0],
        free[1]: [0, 1],
      });
    });

    test('nothing can be noted where nobody can stand', () {
      final blocked = [
        for (var c = 0; c < z.cellCount; c++)
          if (z.isBlocked(c)) c,
      ].first;
      game.tapCell(blocked);
      expect(game.notedCell, isNull);
      expect(game.message!.tone, Tone.bad);
      game.select(0);
      game.tapCell(blocked);
      expect(game.progress.notes, isEmpty);
    });

    test('notes survive a restart, and saves without notes still open', () {
      game.tapCell(free[0]);
      game.select(0);
      game.select(1);
      final save = game.progress.encode();
      expect(CaseProgress.decode(save)!.notes, {
        free[0]: {0, 1},
      });
      final old = jsonDecode(save) as Map<String, dynamic>..remove('notes');
      expect(CaseProgress.decode(jsonEncode(old))!.notes, isEmpty);
    });

    test('the tool is put down once everyone is placed', () {
      for (var p = 0; p < z.n; p++) {
        game.place(p, z.solution[p]);
      }
      expect(game.tool, isNull);
    });
  });

  test('starting a case again wipes it', () {
    game.place(0, z.solution[0]);
    game.reset();
    expect(game.positions, isEmpty);
    expect(store.progressOf(z).started, isFalse);
  });

  test('the home screen offers the last unfinished case, then the first unsolved one', () {
    expect(store.nextCase, puzzles[0]);
    store.lastCase = puzzles[4];
    expect(store.nextCase, puzzles[4]);
    store.progressOf(puzzles[4]).solved = true;
    expect(store.nextCase, puzzles[0]);
  });
}
