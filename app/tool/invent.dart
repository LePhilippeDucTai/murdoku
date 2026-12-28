// Invents cases as the app does and prints them as a puzzle file, to check them in number:
//
//   dart run tool/invent.dart 300 [seed] > /tmp/cases.json && python3 ../verify.py /tmp/cases.json
//
// The time each level takes goes to the error output.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sans_alibi/generator/generator.dart';
import 'package:sans_alibi/model/puzzle.dart';

void main(List<String> args) {
  final count = args.isEmpty ? 30 : int.parse(args[0]);
  final generator = CaseGenerator(
    Random(args.length > 1 ? int.parse(args[1]) : null),
  );
  final times = {for (final level in Level.values) level: <int>[]};
  final sizes = <int, List<int>>{};
  final cases = <Puzzle>[];
  for (var i = 0; i < count; i++) {
    final level = Level.values[i % Level.values.length];
    final watch = Stopwatch()..start();
    cases.add(generator.invent(level, id: i + 1));
    times[level]!.add(watch.elapsedMilliseconds);
    (sizes[cases.last.n] ??= []).add(watch.elapsedMilliseconds);
  }
  stdout.writeln(jsonEncode(cases));
  for (final MapEntry(key: label, value: ms) in {
    for (final e in times.entries) e.key.label: e.value,
    for (final e in sizes.entries) '${e.key}x${e.key}': e.value,
  }.entries) {
    if (ms.isEmpty) continue;
    ms.sort();
    stderr.writeln(
      '$label: median ${ms[ms.length ~/ 2]} ms, longest ${ms.last} ms',
    );
  }
}
