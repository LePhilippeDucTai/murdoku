import 'dart:convert';

enum Level {
  easy('Facile'),
  medium('Moyen'),
  hard('Difficile'),
  expert('Expert');

  const Level(this.label);
  final String label;
}

/// What can stand on a cell of the floor plan.
enum Furniture {
  table('table', 'Table', blocking: true),
  plant('plante', 'Plante', blocking: true),
  shelf('etagere', 'Étagère', blocking: true),
  piano('piano', 'Piano', blocking: true),
  chair('chaise', 'Chaise', blocking: false),
  bed('lit', 'Lit', blocking: false),
  rug('tapis', 'Tapis', blocking: false);

  const Furniture(this.key, this.label, {required this.blocking});

  /// Name used in the puzzle file.
  final String key;
  final String label;

  /// Nobody can stand on a blocking piece of furniture.
  final bool blocking;

  /// "une table", "un lit".
  String get withArticle => switch (this) {
    table || plant || shelf || chair => 'une ${label.toLowerCase()}',
    piano || bed || rug => 'un ${label.toLowerCase()}',
  };

  static Furniture? parse(Object? key) {
    if (key == null) return null;
    return values.firstWhere((f) => f.key == key);
  }
}

enum ClueType {
  room,
  notRoom,
  row,
  col,
  on,
  free,
  next,
  edge,
  inner,
  alone,
  same,
  diff,
  north,
  west,
  nextTo,
}

/// "la cave", "le bureau": the name of a room with its article. No room of the game starts with
/// a vowel sound ("hall" takes "le").
String roomWithArticle(String room) {
  const feminine = {
    'Cuisine',
    'Biblioth\u00e8que',
    'Chambre',
    'Salle de bain',
    'V\u00e9randa',
    'Salle \u00e0 manger',
    'Cave',
  };
  return '${feminine.contains(room) ? 'la' : 'le'} ${room.toLowerCase()}';
}

class Person {
  const Person({
    required this.name,
    required this.feminine,
    required this.isVictim,
  });

  final String name;
  final bool feminine;
  final bool isVictim;

  String get firstName => name.split(' ').first;
  String get lastName => name.split(' ').last;
  String get initial => name.substring(0, 1);

  /// Rank of a suspect in the recurring cast (Agathe is 0, Basile is 1...).
  int get castIndex => name.codeUnitAt(0) - 0x41;
}

class Clue {
  const Clue({
    required this.type,
    required this.text,
    required this.p,
    this.q,
    this.value,
    this.furniture,
  });

  final ClueType type;
  final String text;

  /// The person the clue is about.
  final int p;

  /// The second person, for a clue that relates two people.
  final int? q;

  /// A room, row or column index, depending on [type].
  final int? value;

  /// The piece of furniture, for [ClueType.on] and [ClueType.next].
  final Furniture? furniture;

  bool involves(int person) => p == person || q == person;
}

class Puzzle {
  Puzzle({
    required this.id,
    required this.level,
    required this.n,
    required this.rooms,
    required this.roomOf,
    required this.furniture,
    required this.people,
    required this.victim,
    required this.murderer,
    required this.solution,
    required this.clues,
  });

  factory Puzzle.fromJson(Map<String, dynamic> j) {
    return Puzzle(
      id: j['id'] as int,
      level: Level.values.byName(j['level'] as String),
      n: j['N'] as int,
      rooms: (j['rooms'] as List).cast<String>(),
      roomOf: (j['roomOf'] as List).cast<int>(),
      furniture: [for (final o in j['obj'] as List) Furniture.parse(o)],
      people: [
        for (final p in j['people'] as List)
          Person(
            name: p['name'] as String,
            feminine: p['g'] == 'f',
            isVictim: p['victim'] == true,
          ),
      ],
      victim: j['victim'] as int,
      murderer: j['murderer'] as int,
      solution: (j['solution'] as List).cast<int>(),
      clues: [
        for (final c in j['clues'] as List)
          () {
            final d = c['c'] as Map<String, dynamic>;
            final v = d['v'];
            return Clue(
              type: ClueType.values.byName(d['t'] as String),
              text: c['text'] as String,
              p: d['p'] as int,
              q: d['q'] as int?,
              value: v is int ? v : null,
              furniture: v is String ? Furniture.parse(v) : null,
            );
          }(),
      ],
    );
  }

  /// The same form as in the puzzle file.
  Map<String, dynamic> toJson() => {
    'id': id,
    'level': level.name,
    'N': n,
    'rooms': rooms,
    'roomOf': roomOf,
    'obj': [for (final f in furniture) f?.key],
    'people': [
      for (final p in people)
        {
          'name': p.name,
          'g': p.feminine ? 'f' : 'm',
          if (p.isVictim) 'victim': true,
        },
    ],
    'victim': victim,
    'murderer': murderer,
    'solution': solution,
    'clues': [
      for (final c in clues)
        {
          'p': c.p,
          'text': c.text,
          'c': {
            't': c.type.name,
            'p': c.p,
            'q': ?c.q,
            'v': ?(c.value ?? c.furniture?.key),
          },
        },
    ],
  };

  /// The same plan and people, with other clues.
  Puzzle withClues(List<Clue> clues) => Puzzle(
    id: id,
    level: level,
    n: n,
    rooms: rooms,
    roomOf: roomOf,
    furniture: furniture,
    people: people,
    victim: victim,
    murderer: murderer,
    solution: solution,
    clues: clues,
  );

  static List<Puzzle> listFromJson(String source) {
    return [
      for (final j in jsonDecode(source) as List)
        Puzzle.fromJson(j as Map<String, dynamic>),
    ];
  }

  final int id;
  final Level level;

  /// The plan is an [n] by [n] grid, and there are [n] people.
  final int n;
  final List<String> rooms;

  /// Room index of each cell, row by row.
  final List<int> roomOf;
  final List<Furniture?> furniture;
  final List<Person> people;
  final int victim;
  final int murderer;

  /// Cell of each person in the unique solution.
  final List<int> solution;
  final List<Clue> clues;

  int get cellCount => n * n;
  int rowOf(int cell) => cell ~/ n;
  int colOf(int cell) => cell % n;
  bool isBlocked(int cell) => furniture[cell]?.blocking ?? false;
  bool isEdge(int cell) =>
      rowOf(cell) == 0 ||
      colOf(cell) == 0 ||
      rowOf(cell) == n - 1 ||
      colOf(cell) == n - 1;

  /// Name of a cell as the clues spell it: column letter then row number.
  String cellName(int cell) =>
      '${String.fromCharCode(0x41 + colOf(cell))}${rowOf(cell) + 1}';

  /// Cells that share a side with [cell].
  Iterable<int> neighbours(int cell) sync* {
    final r = rowOf(cell), c = colOf(cell);
    if (r > 0) yield cell - n;
    if (r < n - 1) yield cell + n;
    if (c > 0) yield cell - 1;
    if (c < n - 1) yield cell + 1;
  }

  String get caseTitle => 'L\u2019affaire ${people[victim].lastName}';
  String get sizeLabel => '$n\u00d7$n';
}
