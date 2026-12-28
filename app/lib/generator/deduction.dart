import 'dart:typed_data';

import '../model/puzzle.dart';
import '../model/rules.dart';

/// A clue with the cells it leaves to its person, ready for [Deduction]. Null for a clue that
/// depends on where the others are.
class Rule {
  Rule(Puzzle plan, this.clue)
    : cells = clue.q == null && clue.type != ClueType.alone
          ? cellSet(plan, cellsAllowedBy(plan, clue, const {})!)
          : null;

  final Clue clue;
  final Int64List? cells;
}

/// The integers it takes to give one bit to each cell of [plan].
int _wordsFor(Puzzle plan) => (plan.cellCount + 63) >> 6;

/// A set of cells of [plan], as bits.
Int64List cellSet(Puzzle plan, Iterable<int> cells) {
  final set = Int64List(_wordsFor(plan));
  for (final c in cells) {
    set[c >> 6] |= 1 << (c & 63);
  }
  return set;
}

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
/// Where people may still stand is one list, `open`: the set of cells of the first person, then
/// that of the second, and so on, each on [_words] integers.
class Deduction {
  Deduction(this.plan)
    : _n = plan.n,
      _words = _wordsFor(plan),
      _free = cellSet(plan, [
        for (var c = 0; c < plan.cellCount; c++)
          if (!plan.isBlocked(c)) c,
      ]),
      _lines = [
        for (final lineOf in [plan.rowOf, plan.colOf])
          [
            for (var i = 0; i < plan.n; i++)
              cellSet(plan, [
                for (var c = 0; c < plan.cellCount; c++)
                  if (lineOf(c) == i) c,
              ]),
          ],
      ],
      _rooms = [
        for (var r = 0; r < plan.rooms.length; r++)
          cellSet(plan, [
            for (var c = 0; c < plan.cellCount; c++)
              if (plan.roomOf[c] == r) c,
          ]),
      ],
      _linesOf = List.filled(plan.n, 0) {
    for (final type in _between) {
      List<Int64List> partners(bool Function(int a, int b) test) => [
        for (var a = 0; a < plan.cellCount; a++)
          cellSet(plan, [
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
  final int _words;
  final Int64List _free;

  /// The cells of each row, then of each column.
  final List<List<Int64List>> _lines;
  final List<Int64List> _rooms;

  /// For each clue between two people: the cells that suit the second person for each cell of
  /// the first, then the other way round.
  final Map<ClueType, (List<Int64List>, List<Int64List>)> _partners = {};

  /// The rows, or the columns, that each person can reach, as bits. Only used by [_settle].
  final List<int> _linesOf;

  /// Whether the current round of [deduce] has excluded a cell.
  bool _moved = false;

  Int64List _start(List<Rule> rules) {
    final open = Int64List(_n * _words);
    for (var p = 0; p < _n; p++) {
      open.setAll(p * _words, _free);
    }
    for (final Rule(:clue, :cells) in rules) {
      if (cells == null) continue;
      for (var w = 0; w < _words; w++) {
        open[clue.p * _words + w] &= cells[w];
      }
    }
    return open;
  }

  /// Excludes from the cells of [p] those that are in [cells], or with [within] those that are
  /// not. Returns false when none is left.
  bool _exclude(Int64List open, int p, Int64List cells, {bool within = false}) {
    var some = 0;
    for (var w = 0; w < _words; w++) {
      final i = p * _words + w;
      final left = open[i] & (within ? cells[w] : ~cells[w]);
      if (left != open[i]) {
        open[i] = left;
        _moved = true;
      }
      some |= left;
    }
    return some != 0;
  }

  bool _touches(Int64List open, int p, Int64List cells) {
    for (var w = 0; w < _words; w++) {
      if (open[p * _words + w] & cells[w] != 0) return true;
    }
    return false;
  }

  int _cellsLeft(Int64List open, int p) {
    var count = 0;
    for (var w = 0; w < _words; w++) {
      count += _count(open[p * _words + w]);
    }
    return count;
  }

  /// The room someone must be in, or -1 while several are possible.
  int _roomFor(Int64List open, int p) {
    var room = -1;
    for (var r = 0; r < _rooms.length; r++) {
      if (!_touches(open, p, _rooms[r])) continue;
      if (room >= 0) return -1;
      room = r;
    }
    return room;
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
    Int64List open, {
    bool pairs = false,
    bool victimRule = true,
  }) {
    do {
      _moved = false;
      if (!_settleLines(open, pairs: pairs)) return false;
      for (final Rule(:clue) in rules) {
        final q = clue.q;
        if (q != null) {
          final (from, to) = _partners[clue.type]!;
          if (!_match(open, clue.p, from, q) || !_match(open, q, to, clue.p)) {
            return false;
          }
        } else if (clue.type == ClueType.alone) {
          for (var other = 0; other < _n; other++) {
            if (other == clue.p) continue;
            final theirs = _roomFor(open, other);
            if (theirs >= 0 && !_exclude(open, clue.p, _rooms[theirs])) {
              return false;
            }
            final mine = _roomFor(open, clue.p);
            if (mine >= 0 && !_exclude(open, other, _rooms[mine])) return false;
          }
        }
      }
      if (victimRule && !_shareWithVictim(open)) return false;
    } while (_moved);
    return true;
  }

  bool _settleLines(Int64List open, {required bool pairs}) {
    for (final lines in _lines) {
      for (var p = 0; p < _n; p++) {
        var reached = 0;
        for (var i = 0; i < _n; i++) {
          if (_touches(open, p, lines[i])) reached |= 1 << i;
        }
        if (reached == 0) return false;
        _linesOf[p] = reached;
      }
      for (var a = 0; a < _n; a++) {
        if (!_settle(open, lines, 1 << a, 1)) return false;
      }
      if (!pairs) continue;
      for (var a = 0; a < _n; a++) {
        for (var b = a + 1; b < _n; b++) {
          if (!_settle(open, lines, 1 << a | 1 << b, 2)) return false;
        }
      }
    }
    return true;
  }

  /// Reads [group] as [size] people, then as as many lines. People who have no more lines than
  /// they are close them to the others; lines that no more people can reach hold those people.
  bool _settle(Int64List open, List<Int64List> lines, int group, int size) {
    bool keep(int p, int kept) {
      final lost = _linesOf[p] & ~kept;
      if (lost == 0) return true;
      _linesOf[p] &= kept;
      for (var i = 0; i < _n; i++) {
        if (lost & 1 << i != 0) _exclude(open, p, lines[i]);
      }
      return _linesOf[p] != 0;
    }

    var reached = 0, visitors = 0;
    for (var p = 0; p < _n; p++) {
      if (group & 1 << p != 0) reached |= _linesOf[p];
      if (_linesOf[p] & group != 0) visitors |= 1 << p;
    }
    final reach = _count(reached), who = _count(visitors);
    if (reach < size || who < size) return false;
    for (var p = 0; p < _n; p++) {
      if (reach == size && group & 1 << p == 0 && !keep(p, ~reached)) {
        return false;
      }
      if (who == size && visitors & 1 << p != 0 && !keep(p, group)) {
        return false;
      }
    }
    return true;
  }

  /// Excludes the cells of [p] from which none of those of [q] suits.
  bool _match(Int64List open, int p, List<Int64List> partners, int q) {
    var some = 0;
    for (var w = 0; w < _words; w++) {
      final i = p * _words + w;
      var kept = 0;
      for (var left = open[i]; left != 0; left &= left - 1) {
        final bit = left & -left;
        if (_touches(open, q, partners[w << 6 | _indexOf(bit)])) kept |= bit;
      }
      if (kept != open[i]) {
        open[i] = kept;
        _moved = true;
      }
      some |= kept;
    }
    return some != 0;
  }

  bool _shareWithVictim(Int64List open) {
    final victim = plan.victim;
    final sure = List.filled(_rooms.length, 0);
    final maybe = List.filled(_rooms.length, 0);
    for (var q = 0; q < _n; q++) {
      if (q == victim) continue;
      final room = _roomFor(open, q);
      if (room >= 0) sure[room]++;
      for (var r = 0; r < _rooms.length; r++) {
        if (_touches(open, q, _rooms[r])) maybe[r]++;
      }
    }
    for (var r = 0; r < _rooms.length; r++) {
      if ((sure[r] > 1 || maybe[r] == 0) &&
          !_exclude(open, victim, _rooms[r])) {
        return false;
      }
    }
    final r = _roomFor(open, victim);
    if (r < 0 || (sure[r] != 1 && maybe[r] != 1)) return true;
    for (var q = 0; q < _n; q++) {
      if (q == victim ||
          !_touches(open, q, _rooms[r]) ||
          _roomFor(open, q) == r) {
        continue;
      }
      // The place is taken, or this is the only person left to take it.
      if (!_exclude(open, q, _rooms[r], within: sure[r] == 0)) return false;
    }
    return true;
  }

  /// [open], with [p] on a cell given by its integer and its bit there.
  Int64List _suppose(Int64List open, int p, int word, int bit) {
    final next = Int64List.fromList(open);
    for (var w = 0; w < _words; w++) {
      next[p * _words + w] = w == word ? bit : 0;
    }
    return next;
  }

  /// Whether exactly one placement obeys [rules]. The rule about the victim is left out unless
  /// asked for: the statements have to be enough by themselves.
  bool hasOneSolution(List<Rule> rules, {bool victimRule = false}) {
    var found = 0;
    void search(Int64List open) {
      if (!deduce(rules, open, victimRule: victimRule)) return;
      var person = -1, fewest = plan.cellCount + 1;
      for (var p = 0; p < _n; p++) {
        final cells = _cellsLeft(open, p);
        if (cells > 1 && cells < fewest) {
          person = p;
          fewest = cells;
        }
      }
      if (person < 0) {
        found++;
        return;
      }
      for (var w = 0; w < _words; w++) {
        var left = open[person * _words + w];
        for (; left != 0 && found < 2; left &= left - 1) {
          search(_suppose(open, person, w, left & -left));
        }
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
      final left = [for (var p = 0; p < _n; p++) _cellsLeft(open, p)];
      if (left.every((cells) => cells == 1)) return made;
      if (made == max) return null;
      Int64List? best;
      var fewest = 0;
      for (var p = 0; p < _n; p++) {
        if (left[p] == 1) continue;
        for (var w = 0; w < _words; w++) {
          for (var m = open[p * _words + w]; m != 0; m &= m - 1) {
            final cell = m & -m;
            if (deduce(
              rules,
              _suppose(open, p, w, cell),
              victimRule: victimRule,
            )) {
              continue;
            }
            final next = Int64List.fromList(open);
            next[p * _words + w] &= ~cell;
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
      }
      if (best == null) return null;
      open = best;
    }
  }

  /// Whether each of [rules] is needed, even by a player who also uses the rule about the victim.
  bool allNeeded(List<Rule> rules) => rules.every(
    (rule) => !hasOneSolution([
      for (final other in rules)
        if (other != rule) other,
    ], victimRule: true),
  );

  /// What each level asks of the player, from the statements alone:
  /// - easy: each deduction follows from the last;
  /// - medium: still no supposition, but the player has to reason on two people at once;
  /// - hard: one to three suppositions, each refuted by direct reasoning;
  /// - expert: the same on a larger plan.
  ///
  /// The rule about the victim only serves to name the murderer. A player may still use it as a
  /// short cut, but it does not bring the case down to the level below.
  bool suits(List<Rule> rules, Level level) {
    bool direct({required bool pairs, required bool victimRule}) =>
        suppositions(rules, max: 0, pairs: pairs, victimRule: victimRule) == 0;
    return switch (level) {
      Level.easy => direct(pairs: false, victimRule: false),
      Level.medium =>
        direct(pairs: true, victimRule: false) &&
            !direct(pairs: false, victimRule: true),
      Level.hard || Level.expert =>
        !direct(pairs: true, victimRule: true) &&
            (suppositions(rules, max: 3, victimRule: false) ?? 0) > 0,
    };
  }
}
