import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sans_alibi/model/puzzle.dart';
import 'package:sans_alibi/model/rules.dart';

/// How many placements obey every clue of [z] but the one at rank [without]. Stops at two.
int countSolutions(Puzzle z, {int? without}) {
  final clues = [
    for (final (k, c) in z.clues.indexed)
      if (k != without) c,
  ];
  final reduced = Puzzle(
    id: z.id,
    level: z.level,
    n: z.n,
    rooms: z.rooms,
    roomOf: z.roomOf,
    furniture: z.furniture,
    people: z.people,
    victim: z.victim,
    murderer: z.murderer,
    solution: z.solution,
    clues: clues,
  );
  var found = 0;
  void place(int p, Map<int, int> positions) {
    if (p == z.n) {
      if (isSolution(reduced, positions)) found++;
      return;
    }
    for (var cell = 0; cell < z.cellCount && found < 2; cell++) {
      if (z.isBlocked(cell)) continue;
      if (positions.values.any(
        (o) => z.rowOf(o) == z.rowOf(cell) || z.colOf(o) == z.colOf(cell),
      )) {
        continue;
      }
      final next = {...positions, p: cell};
      // "Alone" can only be judged once everyone is there: isSolution does it at the end.
      final broken = clues.any(
        (c) =>
            (c.p == p || c.q == p) &&
            c.type != ClueType.alone &&
            clueHolds(z, c, next) == false,
      );
      if (!broken) place(p + 1, next);
    }
  }

  place(0, const {});
  return found;
}

void main() {
  final puzzles = Puzzle.listFromJson(
    File('assets/puzzles.json').readAsStringSync(),
  );

  test('the app ships thirty cases, ten per level', () {
    expect(puzzles, hasLength(30));
    for (final level in Level.values) {
      expect(puzzles.where((z) => z.level == level), hasLength(10));
    }
    expect(
      {for (final z in puzzles) z.people[z.victim].name},
      hasLength(30),
      reason: 'one victim per case',
    );
  });

  for (final z in puzzles) {
    final solution = {for (var p = 0; p < z.n; p++) p: z.solution[p]};

    test('case ${z.id}: the stored solution obeys every rule', () {
      expect(isSolution(z, solution), isTrue);
      expect(peopleInConflict(z, solution), isEmpty);
      final room = z.roomOf[z.solution[z.victim]];
      final sharing = [
        for (var p = 0; p < z.n; p++)
          if (p != z.victim && z.roomOf[z.solution[p]] == room) p,
      ];
      expect(sharing, [z.murderer]);
    });

    test('case ${z.id}: one solution, and no clue to spare', () {
      expect(countSolutions(z), 1);
      for (final (k, clue) in z.clues.indexed) {
        expect(countSolutions(z, without: k), 2, reason: clue.text);
      }
    });

    test('case ${z.id}: what a clue shows on the plan includes the truth', () {
      for (final clue in z.clues) {
        if (clue.q == null) {
          expect(
            cellsAllowedBy(z, clue, const {}),
            contains(z.solution[clue.p]),
            reason: clue.text,
          );
          expect(
            cellsAllowedBy(z, clue, solution),
            contains(z.solution[clue.p]),
            reason: clue.text,
          );
        } else {
          // Nothing to draw until one of the two people is placed, then the other's cells.
          expect(cellsAllowedBy(z, clue, const {}), isNull);
          expect(
            cellsAllowedBy(z, clue, {clue.p: z.solution[clue.p]}),
            contains(z.solution[clue.q!]),
            reason: clue.text,
          );
          expect(
            cellsAllowedBy(z, clue, {clue.q!: z.solution[clue.q!]}),
            contains(z.solution[clue.p]),
            reason: clue.text,
          );
          expect(cellsAllowedBy(z, clue, solution), isNull);
        }
      }
    });
  }

  test('two people on one row or one column are in conflict', () {
    final z = puzzles.first;
    expect(peopleInConflict(z, {0: 0, 1: 1}), {0, 1});
    expect(peopleInConflict(z, {0: 0, 1: z.n}), {0, 1});
    expect(peopleInConflict(z, {0: 0, 1: z.n + 1}), isEmpty);
  });

  test('a clue cannot be judged before the people it names are placed', () {
    final z = puzzles.first;
    final clue = z.clues.first;
    expect(clueHolds(z, clue, const {}), isNull);
    expect(
      clueHolds(z, clue, {for (var p = 0; p < z.n; p++) p: z.solution[p]}),
      isTrue,
    );
  });

  test('a swapped pair is not a solution', () {
    final z = puzzles.first;
    final swapped = {for (var p = 0; p < z.n; p++) p: z.solution[p]};
    final a = swapped[0]!, b = swapped[1]!;
    swapped[0] = b;
    swapped[1] = a;
    expect(isSolution(z, swapped), isFalse);
  });
}
