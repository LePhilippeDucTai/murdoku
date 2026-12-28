import 'package:sans_alibi/model/puzzle.dart';
import 'package:sans_alibi/model/rules.dart';

/// By brute force and with the rules of the game alone: how many placements obey every clue of [z]
/// but the one at rank [without]. Stops at two. People with the fewest cells go first, which only
/// changes the time it takes.
int countSolutions(Puzzle z, {int? without}) {
  final clues = [
    for (final (k, c) in z.clues.indexed)
      if (k != without) c,
  ];
  final reduced = z.withClues(clues);
  final cells = [
    for (var p = 0; p < z.n; p++)
      [
        for (var c = 0; c < z.cellCount; c++)
          if (!z.isBlocked(c) &&
              clues.every(
                (k) =>
                    k.p != p ||
                    k.q != null ||
                    k.type == ClueType.alone ||
                    clueHolds(z, k, {p: c}) != false,
              ))
            c,
      ],
  ];
  final order = [for (var p = 0; p < z.n; p++) p]
    ..sort((a, b) => cells[a].length.compareTo(cells[b].length));
  var found = 0;
  void place(int rank, Map<int, int> positions) {
    if (rank == z.n) {
      if (isSolution(reduced, positions)) found++;
      return;
    }
    final p = order[rank];
    for (final cell in cells[p]) {
      if (found > 1) return;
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
      if (!broken) place(rank + 1, next);
    }
  }

  place(0, const {});
  return found;
}
