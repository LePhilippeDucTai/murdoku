import 'dart:isolate';
import 'dart:math';

import '../model/puzzle.dart';
import 'deduction.dart';
import 'wording.dart';

/// Makes a new case. [taken] holds the surnames its victim should not bear.
typedef Inventor = Future<Puzzle> Function(
  Level level,
  int id,
  Set<String> taken,
);

/// Invents a case apart from the interface, which stays fluid meanwhile.
Future<Puzzle> inventInBackground(Level level, int id, Set<String> taken) =>
    Isolate.run(
      () => CaseGenerator(Random()).invent(level, id: id, taken: taken),
    );

/// Invents cases: a plan, its furniture, a murder, and just enough clues to solve it.
///
/// The statements of a case leave a single solution, without counting on the rule about the
/// victim. None of them can be spared, even by a player who uses that rule. And the case asks for
/// the reasoning of its level (see [Deduction.suits]).
class CaseGenerator {
  CaseGenerator(this._random);

  final Random _random;

  /// The size of the plan and the number of rooms, drawn at random for each level.
  static const _sizes = {
    Level.easy: [(5, 4), (5, 5), (6, 5), (6, 6)],
    Level.medium: [(6, 5), (6, 6), (7, 6), (7, 7)],
    Level.hard: [(7, 6), (7, 7), (8, 7), (8, 8)],
    Level.expert: [(9, 8), (10, 8)],
  };

  static const _rooms = [
    'Cuisine',
    'Salon',
    'Bureau',
    'Biblioth\u00e8que',
    'Chambre',
    'Salle de bain',
    'Hall',
    'V\u00e9randa',
    'Salle \u00e0 manger',
    'Fumoir',
    'Cave',
    'Grenier',
  ];

  /// The recurring cast, in alphabetical order.
  static const _suspects = [
    ('Agathe', true),
    ('Basile', false),
    ('Capucine', true),
    ('D\u00e9sir\u00e9', false),
    ('Eug\u00e9nie', true),
    ('Firmin', false),
    ('Gertrude', true),
    ('Hector', false),
    ('Ir\u00e8ne', true),
  ];

  // The victim's counter carries a V.
  static const _victims = [
    ('Victor', false),
    ('Violette', true),
    ('Valentin', false),
    ('Vivienne', true),
    ('Virgile', false),
    ('Val\u00e9rie', true),
    ('Vincent', false),
    ('Victoire', true),
    ('Val\u00e8re', false),
    ('V\u00e9ronique', true),
    ('Vital', false),
    ('Virginie', true),
    ('Vianney', false),
    ('Vanessa', true),
    ('Vladimir', false),
    ('Valentine', true),
    ('Vivien', false),
    ('Viviane', true),
  ];

  static const _surnames = [
    'Allard', 'Arnaud', 'Barbier', 'Baudry', 'Berger', 'Bertin', 'Blondel', //
    'Bonnet', 'Bouvier', 'Brunet', 'Carlier', 'Charpentier', 'Clerc',
    'Colin', 'Cordier', 'Courtois', 'Daumas', 'David', 'Delaunay', 'Denis',
    'Dupuis', 'Durand', 'Fabre', 'Ferrand', 'Fleury', 'Fournier', 'Gaillard',
    'Gauthier', 'Gilbert', 'Girard', 'Grandjean', 'Guichard', 'Guillot',
    'Henry', 'Huet', 'Jacquet', 'Joly', 'Klein', 'Lacroix', 'Langlois',
    'Laurent', 'Lebrun', 'Leclerc', 'Lefort', 'Leroux', 'Mallet', 'Marchand',
    'Martel', 'Masson', 'Menard', 'Mercier', 'Meunier', 'Monnier', 'Moulin',
    'Navarro', 'Nicolas', 'Olivier', 'Paris', 'Pasquier', 'Payet', 'Pelletier',
    'Picard', 'Poirier', 'Pr\u00e9vost', 'Quentin', 'Raynaud', 'Regnier', //
    'Rivi\u00e8re', 'Rolland', 'Rousseau', 'Roussel', 'Sabatier', 'Salmon',
    'Schmitt', 'Simon', 'Tanguy', 'Tardieu', 'Thibault', 'Toussaint',
    'Vaillant', 'Verdier', 'Vidal', 'Vinson', 'Voisin', 'Weber', 'Zimmer',
  ];

  /// A new case. Its victim bears none of the names in [taken], as long as some are left.
  Puzzle invent(Level level, {required int id, Set<String> taken = const {}}) {
    while (true) {
      final plan = _drawPlan(level, id, taken);
      final clues = plan == null ? null : _chooseClues(plan);
      if (clues != null) return plan!.withClues(clues);
    }
  }

  /// [z] with statements that leave a single solution. The plan and the solution stay, so what the
  /// player has already placed remains valid. Returns [z] itself when it is already well posed.
  Puzzle mend(Puzzle z) {
    final rules = [for (final clue in z.clues) Rule(z, clue)];
    if (Deduction(z).hasOneSolution(rules)) return z;
    final clues = _chooseClues(z) ?? _chooseClues(z, anyLevel: true);
    return clues == null ? z : z.withClues(clues);
  }

  T _pick<T>(List<T> from) => from[_random.nextInt(from.length)];
  List<T> _shuffled<T>(Iterable<T> items) => [...items]..shuffle(_random);

  /// A plan with everyone on it, still without clues. Null when no room holds two people: the
  /// murder needs one.
  Puzzle? _drawPlan(Level level, int id, Set<String> taken) {
    final (n, roomCount) = _pick(_sizes[level]!);
    final roomOf = _drawRooms(n, roomCount);
    // Person p stands on row p, on a column of their own.
    final columns = _shuffled([for (var c = 0; c < n; c++) c]);
    final solution = [for (var p = 0; p < n; p++) p * n + columns[p]];
    final occupied = {...solution};
    final furniture = [
      for (var c = 0; c < n * n; c++)
        switch (_random.nextDouble()) {
          < 0.2 when !occupied.contains(c) => _pick([
            for (final f in Furniture.values)
              if (f.blocking) f,
          ]),
          > 0.84 => _pick([
            for (final f in Furniture.values)
              if (!f.blocking) f,
          ]),
          _ => null,
        },
    ];

    final pairs = [
      for (var r = 0; r < roomCount; r++)
        [
          for (var p = 0; p < n; p++)
            if (roomOf[solution[p]] == r) p,
        ],
    ].where((people) => people.length == 2).toList();
    if (pairs.isEmpty) return null;
    final [victim, murderer] = _shuffled(_pick(pairs));

    final free = [
      for (final name in _surnames)
        if (!taken.contains(name)) name,
    ];
    final surname = _pick(free.isEmpty ? _surnames : free);
    final (firstName, feminine) = _pick(_victims);
    final suspects = _suspects.iterator;
    return Puzzle(
      id: id,
      level: level,
      n: n,
      rooms: _shuffled(_rooms).sublist(0, roomCount),
      roomOf: roomOf,
      furniture: furniture,
      people: [
        for (var p = 0; p < n; p++)
          if (p == victim)
            Person(
              name: '$firstName $surname',
              feminine: feminine,
              isVictim: true,
            )
          else
            () {
              suspects.moveNext();
              final (name, feminine) = suspects.current;
              return Person(name: name, feminine: feminine, isVictim: false);
            }(),
      ],
      victim: victim,
      murderer: murderer,
      solution: solution,
      clues: const [],
    );
  }

  /// Grows [count] rooms from as many seeds until they fill the plan, and starts again while one
  /// of them is tiny or takes too much of it.
  List<int> _drawRooms(int n, int count) {
    while (true) {
      final room = List.filled(n * n, -1);
      final seeds = _shuffled([for (var c = 0; c < n * n; c++) c]);
      for (var r = 0; r < count; r++) {
        room[seeds[r]] = r;
      }
      for (var left = n * n - count; left > 0;) {
        final from = _random.nextInt(n * n);
        if (room[from] < 0) continue;
        final (dr, dc) = _pick(const [(-1, 0), (1, 0), (0, -1), (0, 1)]);
        final r = from ~/ n + dr, c = from % n + dc;
        if (r < 0 || r >= n || c < 0 || c >= n || room[r * n + c] >= 0) {
          continue;
        }
        room[r * n + c] = room[from];
        left--;
      }
      final sizes = List.filled(count, 0);
      for (final r in room) {
        sizes[r]++;
      }
      final largest = (n * n / count).ceil() * 1.8;
      if (sizes.every((s) => s >= 3 && s <= largest)) return room;
    }
  }

  /// Everything true that a clue can say about the plan.
  List<Rule> _everyClue(Puzzle z) {
    final clues = <Clue>[];
    void add(ClueType type, int p, {int? q, int? value, Furniture? furniture}) {
      clues.add(
        Clue(
          type: type,
          text: wordClue(z, type, p, q: q, value: value, furniture: furniture),
          p: p,
          q: q,
          value: value,
          furniture: furniture,
        ),
      );
    }

    int roomFor(int p) => z.roomOf[z.solution[p]];
    for (var p = 0; p < z.n; p++) {
      final cell = z.solution[p], room = roomFor(p);
      add(ClueType.room, p, value: room);
      add(ClueType.row, p, value: z.rowOf(cell));
      add(ClueType.col, p, value: z.colOf(cell));
      final others = _shuffled([
        for (var r = 0; r < z.rooms.length; r++)
          if (r != room) r,
      ]);
      for (final r in others.take(2)) {
        add(ClueType.notRoom, p, value: r);
      }
      final under = z.furniture[cell];
      under == null
          ? add(ClueType.free, p)
          : add(ClueType.on, p, furniture: under);
      for (final f in {for (final c in z.neighbours(cell)) ?z.furniture[c]}) {
        add(ClueType.next, p, furniture: f);
      }
      // The first cases stay with clues that can be read straight off the plan.
      if (z.level == Level.easy) continue;
      add(z.isEdge(cell) ? ClueType.edge : ClueType.inner, p);
      var company = false;
      for (var q = 0; q < z.n; q++) {
        if (q == p) continue;
        final other = z.solution[q];
        final together = roomFor(q) == room;
        company |= together;
        // No clue gives the murder away.
        final crime = {p, q}.containsAll([z.victim, z.murderer]);
        if (q > p && !crime) {
          add(together ? ClueType.same : ClueType.diff, p, q: q);
          if ((z.rowOf(cell) - z.rowOf(other)).abs() == 1 &&
              (z.colOf(cell) - z.colOf(other)).abs() == 1) {
            add(ClueType.nextTo, p, q: q);
          }
        }
        if (z.rowOf(cell) < z.rowOf(other)) add(ClueType.north, p, q: q);
        if (z.colOf(cell) < z.colOf(other)) add(ClueType.west, p, q: q);
      }
      if (!company) add(ClueType.alone, p);
    }
    return [for (final clue in clues) Rule(z, clue)];
  }

  /// Draws sets of clues where none can be spared and that suit the level, and returns the best
  /// one. Null when the plan yields none: it is given up early when none comes at first.
  List<Clue>? _chooseClues(Puzzle z, {bool anyLevel = false}) {
    final deduction = Deduction(z);
    final all = _everyClue(z);
    if (!deduction.hasOneSolution(all)) return null;
    List<Rule>? best;
    var lowest = double.infinity;
    // Good sets are common at the easy level, and each takes longer to find on a larger plan.
    final enough = z.level == Level.easy ? 40 : 4;
    for (
      var tries = 0, found = 0;
      tries < (found == 0 ? 80 : 200) && found < enough;
      tries++
    ) {
      // Direct clues make the case easier: how early they come varies from one try to the next.
      // Past the easy level they come later, or nearly every try would be too easy. On the
      // largest plans that is less of a risk, and indirect clues take much longer to weigh.
      final taste =
          _random.nextDouble() * 1.5 +
          switch (z.level) {
            Level.easy => 0.25,
            Level.medium => -1,
            Level.hard => -0.75,
            Level.expert => -0.25,
          };
      final rank = {
        for (final rule in all)
          rule:
              _random.nextDouble() +
              switch (rule.clue.type) {
                ClueType.room ||
                ClueType.row ||
                ClueType.col ||
                ClueType.on => -taste,
                // There are many of these: without this they would crowd out the others.
                ClueType.notRoom => 0.5,
                ClueType.north || ClueType.west => 0.25,
                _ => 0,
              },
      };
      final pool = [...all]..sort((a, b) => rank[a]!.compareTo(rank[b]!));
      // The fewest clues, in that order, that leave a single solution.
      var low = 0, high = pool.length;
      while (low < high) {
        final middle = (low + high) ~/ 2;
        deduction.hasOneSolution(pool.sublist(0, middle))
            ? high = middle
            : low = middle + 1;
      }
      var kept = pool.sublist(0, high);
      // One pass is enough: a clue that is needed now stays needed once others have gone.
      for (final rule in _shuffled(kept)) {
        final without = [
          for (final other in kept)
            if (other != rule) other,
        ];
        if (deduction.hasOneSolution(without)) kept = without;
      }
      if (!(anyLevel || deduction.suits(kept, z.level)) ||
          !deduction.allNeeded(kept)) {
        continue;
      }
      found++;
      final score = _dullness(z, kept);
      if (score < lowest) {
        lowest = score;
        best = kept;
      }
    }
    if (best == null) return null;
    return [
      for (var p = 0; p < z.n; p++)
        for (final rule in best)
          if (rule.clue.p == p) rule.clue,
    ];
  }

  /// Lower is better: varied clues, spread over everyone, few that only say where not to look
  /// and, past the easy level, some that link two people.
  double _dullness(Puzzle z, List<Rule> rules) {
    final byType = <ClueType, int>{}, byPerson = <int, int>{};
    final named = <int>{};
    var links = 0, vague = 0;
    for (final Rule(:clue) in rules) {
      byType.update(clue.type, (n) => n + 1, ifAbsent: () => 1);
      byPerson.update(clue.p, (n) => n + 1, ifAbsent: () => 1);
      named.addAll([clue.p, ?clue.q]);
      if (clue.q != null) links++;
      if (clue.type == ClueType.notRoom || clue.type == ClueType.diff) vague++;
    }
    double crowding(Iterable<int> counts) =>
        counts.fold(0, (sum, n) => sum + (n - 1) * (n - 1));
    return rules.length +
        crowding(byType.values) * 0.5 +
        crowding(byPerson.values) +
        (z.n - named.length) * 3 +
        (z.level == Level.easy ? 0 : max(0, 2 - links) * 4) +
        vague;
  }
}
