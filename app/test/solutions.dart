import 'package:sans_alibi/model/puzzle.dart';
import 'package:sans_alibi/model/rules.dart';

/// By brute force and with the rules of the game alone: how many placements obey every clue of [z]
/// but the one at rank [without]. The rule about the victim is left out unless [victimRule] is set.
/// Stops at two. The next person placed is always the one with the fewest cells left, which only
/// changes the time it takes.
int countSolutions(Puzzle z, {int? without, bool victimRule = false}) {
  final clues = [
    for (final (k, c) in z.clues.indexed)
      if (k != without) c,
  ];
  final reduced = z.withClues(clues);
  var found = 0;
  void place(Map<int, int> positions, Map<int, List<int>> left) {
    if (left.isEmpty) {
      if (victimRule
          ? isSolution(reduced, positions)
          : clues.every((c) => clueHolds(z, c, positions)!)) {
        found++;
      }
      return;
    }
    final p = left.keys.reduce(
      (a, b) => left[b]!.length < left[a]!.length ? b : a,
    );
    for (final cell in left[p]!) {
      if (found > 1) return;
      final next = {...positions, p: cell};
      place(next, {
        for (final MapEntry(key: q, value: cells) in left.entries)
          if (q != p)
            q: [
              for (final c in cells)
                if (z.rowOf(c) != z.rowOf(cell) &&
                    z.colOf(c) != z.colOf(cell) &&
                    // "Alone" can only be judged once everyone is there.
                    clues.every(
                      (k) =>
                          k.q == null ||
                          !(k.p == p && k.q == q || k.p == q && k.q == p) ||
                          clueHolds(z, k, {p: cell, q: c})!,
                    ))
                  c,
            ],
      });
    }
  }

  place(const {}, {
    for (var p = 0; p < z.n; p++)
      p: [
        for (var c = 0; c < z.cellCount; c++)
          if (!z.isBlocked(c) &&
              clues.every(
                (k) =>
                    k.p != p ||
                    k.q != null ||
                    k.type == ClueType.alone ||
                    clueHolds(z, k, {p: c})!,
              ))
            c,
      ],
  });
  return found;
}
