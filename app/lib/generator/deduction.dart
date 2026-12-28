import '../model/puzzle.dart';
import '../model/rules.dart';

/// A clue with the cells it leaves to its person, ready for [Deduction]. The cells say nothing
/// for a clue that depends on where the others are.
class Rule {
  Rule(Puzzle plan, this.clue)
    : cells = clue.q == null && clue.type != ClueType.alone
          ? maskOf(cellsAllowedBy(plan, clue, const {})!)
          : -1;

  final Clue clue;
  final int cells;
}

/// A set of cells as the bits of an integer: a plan has 64 cells at most.
int maskOf(Iterable<int> cells) => cells.fold(0, (m, c) => m | 1 << c);

int _count(int m) {
  var n = 0;
  for (; m != 0; m &= m - 1) {
    n++;
  }
  return n;
}

/// The only bit of [bit]. Bit 63 is the sign, which [int.bitLength] does not count.
int _indexOf(int bit) => bit < 0 ? 63 : bit.bitLength - 1;

/// Reasons on a plan the way a player does, to tell whether a set of clues leaves a single
/// solution and how hard it is to find. The clues of the plan itself are ignored: every method
/// takes the ones to reason with.
///
/// Where people may still stand is a list with one set of cells per person.
class Deduction {
  Deduction(this.plan)
    : _n = plan.n,
      _free = maskOf([
        for (var c = 0; c < plan.cellCount; c++)
          if (!plan.isBlocked(c)) c,
      ]),
      _lines = [
        for (final lineOf in [plan.rowOf, plan.colOf])
          [
            for (var i = 0; i < plan.n; i++)
              maskOf([
                for (var c = 0; c < plan.cellCount; c++)
                  if (lineOf(c) == i) c,
              ]),
          ],
      ],
      _rooms = [
        for (var r = 0; r < plan.rooms.length; r++)
          maskOf([
            for (var c = 0; c < plan.cellCount; c++)
              if (plan.roomOf[c] == r) c,
          ]),
      ] {
    for (final type in _between) {
      List<int> partners(bool Function(int a, int b) test) => [
        for (var a = 0; a < plan.cellCount; a++)
          maskOf([
            for (var b = 0; b < plan.cellCount; b++)
              if (plan.rowOf(a) != plan.rowOf(b) &&
                  plan.colOf(a) != plan.colOf(b) &&
                  test(a, b))
                b,
          ]),
      ];
      _partners[type] = (
        partners((a, b) => relates(plan, type, a, b)),
        partners((a, b) => relates(plan, type, b, a)),
      );
    }
  }

  static const _between = [
    ClueType.same,
    ClueType.diff,
    ClueType.north,
    ClueType.west,
    ClueType.nextTo,
  ];

  final Puzzle plan;
  final int _n;
  final int _free;

  /// The cells of each row, then of each column.
  final List<List<int>> _lines;
  final List<int> _rooms;

  /// For each clue between two people: the cells that suit the second person for each cell of
  /// the first, then the other way round.
  final Map<ClueType, (List<int>, List<int>)> _partners = {};

  List<int> _start(List<Rule> rules) {
    final open = List.filled(_n, _free);
    for (final rule in rules) {
      open[rule.clue.p] &= rule.cells;
    }
    return open;
  }

  /// The room someone must be in, or -1 while several are possible.
  int _roomFor(int cells) {
    for (var r = 0; r < _rooms.length; r++) {
      if (cells & _rooms[r] != 0) return cells & ~_rooms[r] == 0 ? r : -1;
    }
    return -1;
  }

  /// Takes out of [open] every cell that direct reasoning excludes, until nothing moves. Returns
  /// false on a contradiction. The reasoning is that of a player with crosses:
  /// - a row or column taken by someone is closed to the others, and the last person who can
  ///   reach a row or column has to be there. With [pairs], the same for two people who share
  ///   the same two rows;
  /// - a clue about two people excludes a cell that leaves the other one nowhere to stand;
  /// - someone who is alone keeps the others out of the room;
  /// - with [victimRule], the victim shares the room with exactly one person.
  bool deduce(
    List<Rule> rules,
    List<int> open, {
    bool pairs = false,
    bool victimRule = true,
  }) {
    var moved = true;
    bool keep(int p, int cells) {
      final left = open[p] & cells;
      if (left != open[p]) {
        open[p] = left;
        moved = true;
      }
      return left != 0;
    }

    if (open.contains(0)) return false;
    while (moved) {
      moved = false;
      for (final lines in _lines) {
        // Closes the lines of a group to the others when it needs all of them, and keeps on a
        // group of lines the people without whom they would stay empty.
        bool settle(int group, int size) {
          var cells = 0, reach = 0, who = 0, own = 0;
          for (var i = 0; i < _n; i++) {
            if (group & 1 << i == 0) continue;
            cells |= open[i];
            own |= lines[i];
          }
          var closed = 0;
          for (var i = 0; i < _n; i++) {
            if (cells & lines[i] != 0) {
              reach++;
              closed |= lines[i];
            }
            if (open[i] & own != 0) who++;
          }
          if (reach < size || who < size) return false;
          if (reach == size) {
            for (var q = 0; q < _n; q++) {
              if (group & 1 << q == 0 && !keep(q, ~closed)) return false;
            }
          }
          if (who == size) {
            for (var q = 0; q < _n; q++) {
              if (open[q] & own != 0 && !keep(q, own)) return false;
            }
          }
          return true;
        }

        for (var a = 0; a < _n; a++) {
          if (!settle(1 << a, 1)) return false;
        }
        if (!pairs) continue;
        for (var a = 0; a < _n; a++) {
          for (var b = a + 1; b < _n; b++) {
            if (!settle(1 << a | 1 << b, 2)) return false;
          }
        }
      }
      for (final Rule(:clue) in rules) {
        final q = clue.q;
        if (q != null) {
          final (from, to) = _partners[clue.type]!;
          if (!keep(clue.p, _suiting(open[clue.p], from, open[q])) ||
              !keep(q, _suiting(open[q], to, open[clue.p]))) {
            return false;
          }
        } else if (clue.type == ClueType.alone) {
          for (var other = 0; other < _n; other++) {
            if (other == clue.p) continue;
            final theirs = _roomFor(open[other]);
            if (theirs >= 0 && !keep(clue.p, ~_rooms[theirs])) return false;
            final mine = _roomFor(open[clue.p]);
            if (mine >= 0 && !keep(other, ~_rooms[mine])) return false;
          }
        }
      }
      if (victimRule && !_shareWithVictim(open, keep)) return false;
    }
    return true;
  }

  /// The cells of [cells] from which at least one of [others] suits.
  int _suiting(int cells, List<int> partners, int others) {
    var kept = 0;
    for (var left = cells; left != 0; left &= left - 1) {
      final bit = left & -left;
      if (partners[_indexOf(bit)] & others != 0) kept |= bit;
    }
    return kept;
  }

  bool _shareWithVictim(List<int> open, bool Function(int, int) keep) {
    final victim = plan.victim;
    final sure = List.filled(_rooms.length, 0);
    final maybe = List.filled(_rooms.length, 0);
    for (var q = 0; q < _n; q++) {
      if (q == victim) continue;
      final room = _roomFor(open[q]);
      if (room >= 0) sure[room]++;
      for (var r = 0; r < _rooms.length; r++) {
        if (open[q] & _rooms[r] != 0) maybe[r]++;
      }
    }
    var possible = 0;
    for (var r = 0; r < _rooms.length; r++) {
      if (sure[r] <= 1 && maybe[r] >= 1) possible |= _rooms[r];
    }
    if (!keep(victim, possible)) return false;
    final r = _roomFor(open[victim]);
    if (r < 0 || (sure[r] != 1 && maybe[r] != 1)) return true;
    for (var q = 0; q < _n; q++) {
      if (q == victim || open[q] & _rooms[r] == 0 || _roomFor(open[q]) == r) {
        continue;
      }
      // The place is taken, or this is the only person left to take it.
      if (!keep(q, sure[r] == 0 ? _rooms[r] : ~_rooms[r])) return false;
    }
    return true;
  }

  /// Whether exactly one placement obeys [rules].
  bool hasOneSolution(List<Rule> rules) {
    var found = 0;
    void search(List<int> open) {
      if (!deduce(rules, open)) return;
      var person = -1, fewest = 65;
      for (var p = 0; p < _n; p++) {
        final cells = _count(open[p]);
        if (cells > 1 && cells < fewest) {
          person = p;
          fewest = cells;
        }
      }
      if (person < 0) {
        found++;
        return;
      }
      for (var left = open[person]; left != 0 && found < 2; left &= left - 1) {
        search([...open]..[person] = left & -left);
      }
    }

    search(_start(rules));
    return found == 1;
  }

  /// How many times the player has to say "suppose X stands here" and meet a contradiction by
  /// direct reasoning, taking the most telling supposition each time. Zero when direct reasoning
  /// is enough, null past [max] or when a supposition within a supposition would be needed.
  int? suppositions(
    List<Rule> rules, {
    required int max,
    bool pairs = true,
    bool victimRule = true,
  }) {
    var open = _start(rules);
    if (!deduce(rules, open, pairs: pairs, victimRule: victimRule)) return null;
    for (var made = 0; ; made++) {
      if (open.every((cells) => cells & (cells - 1) == 0)) return made;
      if (made == max) return null;
      List<int>? best;
      var fewest = 0;
      for (var p = 0; p < _n; p++) {
        if (open[p] & (open[p] - 1) == 0) continue;
        for (var left = open[p]; left != 0; left &= left - 1) {
          final cell = left & -left;
          if (deduce(rules, [...open]..[p] = cell, victimRule: victimRule)) {
            continue;
          }
          final next = [...open]..[p] = open[p] & ~cell;
          if (!deduce(rules, next, pairs: pairs, victimRule: victimRule)) {
            return null;
          }
          final total = next.fold(0, (sum, cells) => sum + _count(cells));
          if (best == null || total < fewest) {
            best = next;
            fewest = total;
          }
        }
      }
      if (best == null) return null;
      open = best;
    }
  }

  /// What each level asks of the player:
  /// - easy: each deduction follows from the last, and the rule about the victim only serves to
  ///   name the murderer;
  /// - medium: still no supposition, but the easy way is not enough: the player has to use the
  ///   rule about the victim, or reason on two people at once;
  /// - hard: one to three suppositions, each refuted by direct reasoning.
  bool suits(List<Rule> rules, Level level) {
    bool easy() =>
        suppositions(rules, max: 0, pairs: false, victimRule: false) == 0;
    return switch (level) {
      Level.easy => easy(),
      Level.medium => !easy() && suppositions(rules, max: 0) == 0,
      Level.hard => (suppositions(rules, max: 3) ?? 0) > 0,
    };
  }
}
