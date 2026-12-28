// Renders the app's screens to PNG files, to review the design without a device.
//
//   SHOTS_DIR=/some/folder flutter test test/screenshots_test.dart
//
// Without SHOTS_DIR this file does nothing, so it stays out of the way of the test suite.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sans_alibi/data/store.dart';
import 'package:sans_alibi/generator/generator.dart';
import 'package:sans_alibi/main.dart';
import 'package:sans_alibi/model/progress.dart';
import 'package:sans_alibi/model/puzzle.dart';
import 'package:sans_alibi/model/rules.dart';
import 'package:sans_alibi/ui/board_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Device {
  const Device(
    this.name,
    this.size,
    this.ratio, {
    this.top = 0,
    this.bottom = 0,
  });
  final String name;
  final Size size;
  final double ratio;
  final double top;
  final double bottom;
}

const pixel = Device('pixel', Size(412, 915), 2.625, top: 30, bottom: 20);
const small = Device('small', Size(360, 640), 2, top: 24);
const tablet = Device('tablet', Size(1180, 820), 1.5, top: 24);

final _root = GlobalKey();

Future<void> _loadFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest) {
    final loader = FontLoader(family['family'] as String);
    for (final font in family['fonts'] as List) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

Future<Store> _start(
  WidgetTester tester,
  Device device,
  Map<String, Object> saved,
) async {
  tester.view
    ..physicalSize = device.size * device.ratio
    ..devicePixelRatio = device.ratio
    ..padding = FakeViewPadding(
      top: device.top * device.ratio,
      bottom: device.bottom * device.ratio,
    );
  addTearDown(tester.view.reset);
  debugDisableShadows = false;
  SharedPreferences.setMockInitialValues(saved);
  // Reading the cases decodes a large file off the main isolate, which needs real time.
  final store = (await tester.runAsync(Store.load))!;
  await tester.pumpWidget(
    RepaintBoundary(
      key: _root,
      child: SansAlibiApp(store: store),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

Future<void> _shot(WidgetTester tester, String dir, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_root),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(
      pixelRatio: tester.view.devicePixelRatio,
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Offset _cell(WidgetTester tester, Puzzle z, int cell) {
  final board = tester.getRect(find.byType(BoardView));
  final s = (board.width - BoardView.gutter) / z.n;
  return board.topLeft +
      Offset(
        BoardView.gutter + (z.colOf(cell) + 0.5) * s,
        BoardView.gutter + (z.rowOf(cell) + 0.5) * s,
      );
}

String _save(
  Puzzle z, {
  required int placed,
  List<int> marks = const [],
  List<int> struck = const [],
  Map<int, Set<int>> notes = const {},
  bool solved = false,
}) {
  final p = CaseProgress()
    ..seconds = 187
    ..hints = 1
    ..checks = 2
    ..solved = solved
    ..marks = {
      for (final c in marks)
        if (!z.isBlocked(c)) c,
    }
    ..notes = {...notes}
    ..matchClues(z.clues.map((c) => c.text))
    ..struck = {...struck};
  for (var i = 0; i < placed; i++) {
    p.positions[i] = z.solution[i];
  }
  return p.encode();
}

Future<void> _end(WidgetTester tester) async {
  debugDisableShadows = true;
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  final dir = Platform.environment['SHOTS_DIR'];
  if (dir == null) {
    test('screenshots are skipped without SHOTS_DIR', () {});
    return;
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  final all = Puzzle.listFromJson(
    File('assets/puzzles.json').readAsStringSync(),
  );

  // A few invented cases, always the same: two solved and one in progress.
  final generator = CaseGenerator(Random(4));
  final invented = [
    for (final (i, level) in [Level.expert, Level.medium, Level.medium].indexed)
      generator.invent(level, id: 1003 - i),
  ];
  final playedInvented = {
    'invented': jsonEncode(invented),
    'inventedSolved': 2,
    for (final (i, z) in invented.indexed)
      'case.${z.id}': _save(z, placed: i == 0 ? 2 : z.n, solved: i > 0),
  };

  // The largest plan there is.
  final largest = Iterable.generate(
    100,
    (_) => generator.invent(Level.expert, id: 1004),
  ).firstWhere((z) => z.n == 10);
  for (final device in [pixel, small]) {
    testWidgets('expert, ${device.name}', (tester) async {
      await _start(tester, device, {
        'seenRules': true,
        'invented': jsonEncode([largest]),
        'case.${largest.id}': _save(largest, placed: 4),
        'lastCase': largest.id,
      });
      await tester.tap(find.text('Reprendre'));
      await tester.pumpAndSettle();
      await _shot(tester, dir, '${device.name}-expert');
      await _end(tester);
    });
  }

  for (final device in [pixel, small]) {
    testWidgets('home, ${device.name}', (tester) async {
      await _start(tester, device, {
        'seenRules': true,
        'case.1': _save(all[0], placed: 5, solved: true),
        'case.2': _save(all[1], placed: 5, solved: true),
        'case.3': _save(all[2], placed: 3),
        ...playedInvented,
        'lastCase': 3,
      });
      await _shot(tester, dir, '${device.name}-home');
      await _end(tester);
    });

    testWidgets('game, ${device.name}', (tester) async {
      final z = all[device == small ? 27 : 14];
      await _start(tester, device, {
        'seenRules': true,
        'case.${z.id}': _save(z, placed: 3, marks: [1, 2, 9], struck: [0, 1]),
        'lastCase': z.id,
      });
      await tester.tap(find.text('Reprendre'));
      await tester.pumpAndSettle();
      await _shot(tester, dir, '${device.name}-game');

      // Pick someone: their statements stand out.
      await tester.tap(
        find.text(z.people[4].isVictim ? 'Victime' : z.people[4].firstName),
      );
      await tester.pumpAndSettle();
      await _shot(tester, dir, '${device.name}-game-selected');

      // Focus a statement: the plan shows the cells it allows.
      final unary = z.clues.indexWhere(
        (c) =>
            c.type == ClueType.room ||
            c.type == ClueType.next ||
            c.type == ClueType.on,
        2, // after the two that are struck
      );
      final clue = find
          .textContaining(
            z.clues[unary].text.substring(z.clues[unary].text.length - 12),
            findRichText: true,
          )
          .first;
      await tester.ensureVisible(clue);
      await tester.pumpAndSettle();
      await tester.tap(clue);
      await tester.pumpAndSettle();
      await _shot(tester, dir, '${device.name}-game-clue');

      // The same statement with the list pulled up: the plan shows through.
      await tester.tap(find.byTooltip('Agrandir la liste'));
      await tester.pumpAndSettle();
      await _shot(tester, dir, '${device.name}-game-list');
      await tester.tap(find.byTooltip('R\u00e9duire la liste'));
      await tester.pumpAndSettle();

      // A conflict: two people on the same row.
      // The person picked above is still selected.
      await tester.tap(clue);
      await tester.pumpAndSettle();
      final free = [
        for (var c = 0; c < z.cellCount; c++)
          if (z.rowOf(c) == z.rowOf(z.solution[0]) &&
              c != z.solution[0] &&
              !z.isBlocked(c))
            c,
      ].first;
      await tester.tapAt(_cell(tester, z, free));
      await tester.pumpAndSettle();
      await _shot(tester, dir, '${device.name}-game-conflict');
      await _end(tester);
    });
  }

  for (final device in [pixel, small]) {
    testWidgets('notes, ${device.name}', (tester) async {
      final z = all[27];
      // What a player would write with two people placed: for each of the others, the cells
      // their own statements leave them, when they are few.
      final placed = {0: z.solution[0], 1: z.solution[1]};
      final notes = <int, Set<int>>{};
      for (var p = 2; p < z.n; p++) {
        final cells = [
          for (var c = 0; c < z.cellCount; c++)
            if (!z.isBlocked(c) &&
                peopleInConflict(z, {...placed, p: c}).isEmpty &&
                z.clues.every(
                  (k) =>
                      k.p != p ||
                      k.q != null ||
                      (cellsAllowedBy(z, k, placed)?.contains(c) ?? true),
                ))
              c,
        ];
        if (cells.length > 8) continue;
        for (final c in cells) {
          (notes[c] ??= {}).add(p);
        }
      }
      await _start(tester, device, {
        'seenRules': true,
        'case.${z.id}': _save(z, placed: 2, notes: notes),
        'lastCase': z.id,
      });
      await tester.tap(find.text('Reprendre'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      final busiest = notes.entries.reduce(
        (a, b) => b.value.length > a.value.length ? b : a,
      );
      await tester.tapAt(_cell(tester, z, busiest.key));
      await tester.pumpAndSettle();
      await _shot(tester, dir, '${device.name}-notes');
      await _end(tester);
    });
  }

  testWidgets('rules and accusation', (tester) async {
    final z = all[0];
    await _start(tester, pixel, {
      'case.1': _save(z, placed: z.n),
      'lastCase': 1,
    });
    await tester.tap(find.text('Reprendre'));
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'pixel-rules');
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'pixel-game-full');
    await tester.tap(find.text('Conclure'));
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'pixel-accusation');
    final wrong = z.people.indexWhere(
      (p) => !p.isVictim && z.people.indexOf(p) != z.murderer,
    );
    await tester.tap(find.text(z.people[wrong].firstName).last);
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'pixel-accusation-wrong');
    await tester.tap(find.text(z.people[z.murderer].firstName).last);
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'pixel-solved');
    await tester.tap(find.text('Revoir le plan'));
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'pixel-game-closed');
    await _end(tester);
  });

  testWidgets('options and tablet', (tester) async {
    final z = all[20];
    await _start(tester, tablet, {
      'seenRules': true,
      'case.${z.id}': _save(z, placed: 4, marks: [3]),
      'lastCase': z.id,
    });
    await _shot(tester, dir, 'tablet-home');
    await tester.tap(find.text('Reprendre'));
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'tablet-game');
    await tester.tap(find.byTooltip('R\u00e9glages'));
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'tablet-options');
    await _end(tester);
  });

  testWidgets('at night', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    // A statement about two people, neither of them placed yet, cannot be drawn.
    bool undrawn(Clue c) => c.q != null && c.p > 2 && c.q! > 2;
    final z = all.firstWhere(
      (z) => z.level == Level.medium && z.clues.any(undrawn),
    );
    await _start(tester, pixel, {
      'seenRules': true,
      'case.1': _save(all[0], placed: 5, solved: true),
      'case.${z.id}': _save(z, placed: 3, marks: [1, 2, 9], struck: [0]),
      'lastCase': z.id,
    });
    await _shot(tester, dir, 'night-home');
    await tester.tap(find.text('Reprendre'));
    await tester.pumpAndSettle();
    final pair = z.clues.firstWhere(undrawn);
    final clue = find.textContaining(pair.text, findRichText: true);
    await tester.ensureVisible(clue);
    await tester.pumpAndSettle();
    await tester.tap(clue);
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'night-game');
    await tester.tap(find.byTooltip('Agrandir la liste'));
    await tester.pumpAndSettle();
    await _shot(tester, dir, 'night-game-list');
    await _end(tester);
  });
}
