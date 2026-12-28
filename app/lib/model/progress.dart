import 'dart:convert';

/// Everything the player has done on one case. Saved after every move.
class CaseProgress {
  CaseProgress();

  factory CaseProgress.fromJson(Map<String, dynamic> j) {
    return CaseProgress()
      ..positions = {
        for (final e in (j['pos'] as Map<String, dynamic>).entries)
          int.parse(e.key): e.value as int,
      }
      ..marks = {...(j['marks'] as List).cast<int>()}
      ..notes = _notesFrom(j['notes'])
      ..struck = {...(j['struck'] as List).cast<int>()}
      ..wording = j['wording'] as String?
      ..solved = j['solved'] as bool
      ..seconds = j['seconds'] as int
      ..hints = j['hints'] as int
      ..checks = j['checks'] as int
      ..history = (j['history'] as List).cast<String>();
  }

  static CaseProgress? decode(String? source) {
    if (source == null) return null;
    try {
      return CaseProgress.fromJson(jsonDecode(source) as Map<String, dynamic>);
    } on Object {
      // A save written by another version that cannot be read is dropped rather than crashing.
      return null;
    }
  }

  /// Person index to cell.
  Map<int, int> positions = {};

  /// Cells crossed out by the player.
  Set<int> marks = {};

  /// For each cell, the people the player suspects may have stood there. No cell has an empty set.
  Map<int, Set<int>> notes = {};

  /// Clues the player has struck through, by their rank in the case.
  Set<int> struck = {};

  /// The clues [struck] refers to. See [matchClues].
  String? wording;
  bool solved = false;
  int seconds = 0;
  int hints = 0;
  int checks = 0;

  /// Earlier boards, newest last, for undo.
  List<String> history = [];

  bool get started =>
      positions.isNotEmpty ||
      marks.isNotEmpty ||
      notes.isNotEmpty ||
      struck.isNotEmpty ||
      solved;

  /// Forgets the struck clues when the case has been given new ones since the save: their ranks
  /// would point at other sentences. The board itself stays valid.
  void matchClues(Iterable<String> texts) {
    final current = texts.join('\n');
    if (wording != current) struck = {};
    wording = current;
  }

  static const _historyLimit = 60;

  void remember() {
    history.add(
      jsonEncode({
        'pos': _positionsJson(),
        'marks': marks.toList(),
        'notes': _notesJson(),
      }),
    );
    if (history.length > _historyLimit) history.removeAt(0);
  }

  /// Restores the previous board. Returns false when there is nothing to undo.
  bool undo() {
    if (history.isEmpty) return false;
    final j = jsonDecode(history.removeLast()) as Map<String, dynamic>;
    positions = {
      for (final e in (j['pos'] as Map<String, dynamic>).entries)
        int.parse(e.key): e.value as int,
    };
    marks = {...(j['marks'] as List).cast<int>()};
    notes = _notesFrom(j['notes']);
    return true;
  }

  /// Saves and undo steps written before notes existed have none.
  static Map<int, Set<int>> _notesFrom(Object? json) => {
    for (final e in (json as Map<String, dynamic>? ?? const {}).entries)
      int.parse(e.key): {...(e.value as List).cast<int>()},
  };

  Map<String, List<int>> _notesJson() => {
    for (final e in notes.entries) '${e.key}': e.value.toList(),
  };

  Map<String, int> _positionsJson() => {
    for (final e in positions.entries) '${e.key}': e.value,
  };

  String encode() => jsonEncode({
    'pos': _positionsJson(),
    'marks': marks.toList(),
    'notes': _notesJson(),
    'struck': struck.toList(),
    'wording': wording,
    'solved': solved,
    'seconds': seconds,
    'hints': hints,
    'checks': checks,
    'history': history,
  });
}

String formatDuration(int seconds) {
  final m = seconds ~/ 60, s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
