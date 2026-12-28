import 'package:sans_alibi/model/puzzle.dart';
import 'package:sans_alibi/model/rules.dart';

/// By brute force and with the rules of the game alone: how many placements obey every clue of [z] but the one at rank [without]. Stops at two.
int countSolutions(Puzzle z, {int? without}) {
  final clues = [
    for (final (k, c) in z.clues.indexed)
      if (k != without) c,
  ];
  final reduced = z.withClues(clues);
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
