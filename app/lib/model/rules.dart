import 'puzzle.dart';

/// Cells a clue leaves open to the person it is about, given where the others stand.
///
/// For a clue about one person this is every free cell that satisfies it. For a clue that
/// relates two people it is only known once exactly one of them is placed: the result is then
/// what remains for the other one. Returns null when the clue cannot be drawn on the plan.
Set<int>? cellsAllowedBy(Puzzle z, Clue clue, Map<int, int> positions) {
  bool Function(int cell)? test;
  switch (clue.type) {
    case ClueType.room:
      test = (c) => z.roomOf[c] == clue.value;
    case ClueType.notRoom:
      test = (c) => z.roomOf[c] != clue.value;
    case ClueType.row:
      test = (c) => z.rowOf(c) == clue.value;
    case ClueType.col:
      test = (c) => z.colOf(c) == clue.value;
    case ClueType.on:
      test = (c) => z.furniture[c] == clue.furniture;
    case ClueType.free:
      test = (c) => z.furniture[c] == null;
    case ClueType.next:
      test = (c) =>
          z.neighbours(c).any((x) => z.furniture[x] == clue.furniture);
    case ClueType.edge:
      test = z.isEdge;
    case ClueType.inner:
      test = (c) => !z.isEdge(c);
    case ClueType.alone:
      final taken = {
        for (final e in positions.entries)
          if (e.key != clue.p) z.roomOf[e.value],
      };
      test = (c) => !taken.contains(z.roomOf[c]);
    case ClueType.same ||
        ClueType.diff ||
        ClueType.north ||
        ClueType.west ||
        ClueType.nextTo:
      final a = positions[clue.p], b = positions[clue.q];
      if ((a == null) == (b == null)) return null;
      // The clue reads "p relation q": test the missing end against the placed one.
      test = a == null
          ? (c) => relates(z, clue.type, c, b!)
          : (c) => relates(z, clue.type, a, c);
  }
  return {
    for (var c = 0; c < z.cellCount; c++)
      if (!z.isBlocked(c) && test(c)) c,
  };
}

/// Whether someone on [a] and someone on [b] stand as a clue between two people says.
bool relates(Puzzle z, ClueType type, int a, int b) {
  return switch (type) {
    ClueType.same => z.roomOf[a] == z.roomOf[b],
    ClueType.diff => z.roomOf[a] != z.roomOf[b],
    ClueType.north => z.rowOf(a) < z.rowOf(b),
    ClueType.west => z.colOf(a) < z.colOf(b),
    ClueType.nextTo =>
      (z.rowOf(a) - z.rowOf(b)).abs() == 1 &&
          (z.colOf(a) - z.colOf(b)).abs() == 1,
    _ => throw ArgumentError.value(
      type,
      'type',
      'not a clue between two people',
    ),
  };
}

/// Whether [clue] holds for a full or partial placement. Returns null while it cannot be told,
/// because someone it mentions is not placed yet.
bool? clueHolds(Puzzle z, Clue clue, Map<int, int> positions) {
  final a = positions[clue.p];
  if (a == null) return null;
  switch (clue.type) {
    case ClueType.alone:
      if (positions.length < z.n) return null;
      return positions.entries.every(
        (e) => e.key == clue.p || z.roomOf[e.value] != z.roomOf[a],
      );
    case ClueType.same ||
        ClueType.diff ||
        ClueType.north ||
        ClueType.west ||
        ClueType.nextTo:
      final b = positions[clue.q];
      return b == null ? null : relates(z, clue.type, a, b);
    default:
      return cellsAllowedBy(z, clue, positions)!.contains(a);
  }
}

/// Pairs of people who share a row or a column.
List<(int, int)> clashingPairs(Puzzle z, Map<int, int> positions) {
  final list = positions.entries.toList();
  return [
    for (var i = 0; i < list.length; i++)
      for (var j = i + 1; j < list.length; j++)
        if (z.rowOf(list[i].value) == z.rowOf(list[j].value) ||
            z.colOf(list[i].value) == z.colOf(list[j].value))
          (list[i].key, list[j].key),
  ];
}

/// People who share a row or a column with someone else.
Set<int> peopleInConflict(Puzzle z, Map<int, int> positions) => {
  for (final (a, b) in clashingPairs(z, positions)) ...[a, b],
};

/// Whether [positions] is the full solution: everyone placed legally, every clue true, and the
/// victim sharing a room with exactly one person.
bool isSolution(Puzzle z, Map<int, int> positions) {
  if (positions.length != z.n) return false;
  if (positions.values.any(z.isBlocked)) return false;
  if (peopleInConflict(z, positions).isNotEmpty) return false;
  if (z.clues.any((c) => clueHolds(z, c, positions) != true)) return false;
  final room = z.roomOf[positions[z.victim]!];
  return positions.values.where((c) => z.roomOf[c] == room).length == 2;
}
