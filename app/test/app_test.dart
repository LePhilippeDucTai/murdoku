import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sans_alibi/data/store.dart';
import 'package:sans_alibi/generator/generator.dart';
import 'package:sans_alibi/main.dart';
import 'package:sans_alibi/model/puzzle.dart';
import 'package:sans_alibi/ui/board_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final puzzles = Puzzle.listFromJson(
    File('assets/puzzles.json').readAsStringSync(),
  );
  final z = puzzles.first;
  late Store store;

  Future<void> start(
    WidgetTester tester, {
    Map<String, Object> saved = const {'seenRules': true},
  }) async {
    tester.view
      ..physicalSize = const Size(412, 915)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(saved);
    final generator = CaseGenerator(Random(1));
    store = Store(
      await SharedPreferences.getInstance(),
      puzzles,
      inventor: (level, id, taken) async =>
          generator.invent(level, id: id, taken: taken),
    );
    await tester.pumpWidget(SansAlibiApp(store: store));
    await tester.pumpAndSettle();
  }

  /// Leaves the case screen so that its clock stops before the test ends.
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  Offset cell(WidgetTester tester, int index) {
    final board = tester.getRect(find.byType(BoardView));
    final s = (board.width - BoardView.gutter) / z.n;
    return board.topLeft +
        Offset(
          BoardView.gutter + (z.colOf(index) + 0.5) * s,
          BoardView.gutter + (z.rowOf(index) + 0.5) * s,
        );
  }

  String trayName(int person) =>
      z.people[person].isVictim ? 'Victime' : z.people[person].firstName;

  testWidgets('the rules open by themselves the first time only', (
    tester,
  ) async {
    await start(tester, saved: {});
    await tester.tap(find.text('Ouvrir le dossier'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Comment jouer'), findsOneWidget);
    expect(store.seenRules, isTrue);

    // Close the sheet by its scrim, go back, and open the case again: no rules this time.
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.text('Comment jouer'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ouvrir le dossier'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Comment jouer'), findsNothing);
    await finish(tester);
  });

  testWidgets('a whole case, from the home screen to the next case', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Sans Alibi'), findsOneWidget);
    expect(find.text('30 affaires vous attendent'), findsOneWidget);

    await tester.tap(find.text('Ouvrir le dossier'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text(z.caseTitle), findsOneWidget);
    expect(find.text('V\u00e9rifier'), findsOneWidget);

    for (var p = 0; p < z.n; p++) {
      await tester.tap(find.text(trayName(p)));
      await tester.pump();
      await tester.tapAt(cell(tester, z.solution[p]));
      await tester.pumpAndSettle();
    }
    expect(store.progressOf(z).positions, {
      for (var p = 0; p < z.n; p++) p: z.solution[p],
    });

    await tester.tap(find.text('Conclure'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Qui a tu\u00e9'), findsOneWidget);

    final innocent = [
      for (var p = 0; p < z.n; p++)
        if (p != z.victim && p != z.murderer) p,
    ].first;
    await tester.tap(find.text(z.people[innocent].firstName).last);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('n\u2019\u00e9tait pas dans la pi\u00e8ce'),
      findsOneWidget,
    );
    expect(store.progressOf(z).solved, isFalse);

    await tester.tap(find.text(z.people[z.murderer].firstName).last);
    await tester.pumpAndSettle();
    expect(
      find.text('C\u2019\u00e9tait ${z.people[z.murderer].firstName}'),
      findsOneWidget,
    );
    expect(store.progressOf(z).solved, isTrue);

    await tester.tap(find.text('Affaire suivante'));
    await tester.pumpAndSettle();
    expect(find.text(puzzles[1].caseTitle), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('1 sur 30 affaires class\u00e9es'), findsOneWidget);
    await finish(tester);
  });

  testWidgets(
    'people can be dragged from the tray, between cells and off the plan',
    (tester) async {
      await start(tester);
      await tester.tap(find.text('Ouvrir le dossier'), warnIfMissed: false);
      await tester.pumpAndSettle();
      final progress = store.progressOf(z);
      final free = [
        for (var c = 0; c < z.cellCount; c++)
          if (!z.isBlocked(c)) c,
      ];

      // The carried badge floats above the finger, and lands on the cell under the badge.
      Future<void> drag(Offset from, Offset to) async {
        final board = tester.getRect(find.byType(BoardView));
        final lift = Offset(
          0,
          ((board.width - BoardView.gutter) / z.n * 0.95).clamp(36, 1000),
        );
        final gesture = await tester.startGesture(from);
        await gesture.moveBy(const Offset(0, -30));
        await tester.pump();
        await gesture.moveTo(to + lift);
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
      }

      await drag(
        tester.getCenter(find.text(trayName(1))),
        cell(tester, free[0]),
      );
      expect(progress.positions, {1: free[0]});

      await drag(cell(tester, free[0]), cell(tester, free[1]));
      expect(progress.positions, {1: free[1]});

      final board = tester.getRect(find.byType(BoardView));
      await drag(
        cell(tester, free[1]),
        board.bottomCenter + const Offset(0, 220),
      );
      expect(progress.positions, isEmpty);
      await finish(tester);
    },
  );

  testWidgets(
    'a long press crosses a cell out, and the cross mode paints several',
    (tester) async {
      await start(tester);
      await tester.tap(find.text('Ouvrir le dossier'), warnIfMissed: false);
      await tester.pumpAndSettle();
      final progress = store.progressOf(z);
      final row = [
        for (var c = 0; c < z.cellCount; c++)
          if (!z.isBlocked(c)) c,
      ];

      await tester.longPressAt(cell(tester, row[0]));
      await tester.pumpAndSettle();
      expect(progress.marks, {row[0]});

      await tester.tap(find.text('Croix'));
      await tester.pump();
      await tester.tapAt(cell(tester, row[1]));
      await tester.pump();
      expect(progress.marks, {row[0], row[1]});

      await tester.tap(find.text('Annuler'));
      await tester.pump();
      expect(progress.marks, {row[0]});
      await finish(tester);
    },
  );

  testWidgets('several people can be noted on a cell, or one on many', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Ouvrir le dossier'), warnIfMissed: false);
    await tester.pumpAndSettle();
    final progress = store.progressOf(z);
    final a = z.solution[0], b = z.solution[1];

    await tester.tap(find.text('Notes'));
    await tester.pump();
    await tester.tapAt(cell(tester, a));
    await tester.pump();
    await tester.tap(find.text(trayName(0)));
    await tester.tap(find.text(trayName(1)));
    await tester.pumpAndSettle();
    expect(progress.notes, {
      a: {0, 1},
    });

    // Released, the cell gives way to a person: a stroke then notes them along the way.
    await tester.tapAt(cell(tester, a));
    await tester.pump();
    await tester.tap(find.text(trayName(2)));
    await tester.pump();
    final free = [
      for (var c = 0; c < z.n - 1; c++)
        if (!z.isBlocked(c) && !z.isBlocked(c + 1)) c,
    ].first;
    final gesture = await tester.startGesture(cell(tester, free));
    await gesture.moveTo(cell(tester, free) + const Offset(20, 0));
    await tester.pump();
    await gesture.moveTo(cell(tester, free + 1));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(progress.notes[free], contains(2));
    expect(progress.notes[free + 1], contains(2));
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(progress.notes, {
      a: {0, 1},
    });

    // Dropping someone from the tray notes them too, instead of placing them.
    final board = tester.getRect(find.byType(BoardView));
    final lift = ((board.width - BoardView.gutter) / z.n * 0.95).clamp(
      36,
      1000,
    );
    final carry = await tester.startGesture(
      tester.getCenter(find.text(trayName(2))),
    );
    await carry.moveBy(const Offset(0, -30));
    await tester.pump();
    await carry.moveTo(cell(tester, b) + Offset(0, lift.toDouble()));
    await tester.pump();
    await carry.up();
    await tester.pumpAndSettle();
    expect(progress.notes[b], {2});
    expect(progress.positions, isEmpty);
    await finish(tester);
  });

  testWidgets('an invented case, then another one', (tester) async {
    await start(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Moyen'));
    await tester.pumpAndSettle();
    final first = store.invented.single;
    expect(first.level, Level.medium);
    expect(find.text(first.caseTitle), findsOneWidget);

    // All but one are in place already: only the end matters here.
    final positions = store.progressOf(first).positions;
    for (var p = 1; p < first.n; p++) {
      positions[p] = first.solution[p];
    }
    final name = first.people[0].isVictim
        ? 'Victime'
        : first.people[0].firstName;
    await tester.tap(find.text(name));
    await tester.pump();
    final board = tester.getRect(find.byType(BoardView));
    final s = (board.width - BoardView.gutter) / first.n;
    await tester.tapAt(
      board.topLeft +
          Offset(
            BoardView.gutter + (first.colOf(first.solution[0]) + 0.5) * s,
            BoardView.gutter + (first.rowOf(first.solution[0]) + 0.5) * s,
          ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conclure'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(first.people[first.murderer].firstName).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nouvelle affaire'));
    await tester.pumpAndSettle();
    final second = store.invented.first;
    expect(second.id, isNot(first.id));
    expect(second.level, Level.medium);
    expect(find.text(second.caseTitle), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('1 classée'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a saved case is offered again on the home screen', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Ouvrir le dossier'), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text(trayName(0)));
    await tester.pump();
    await tester.tapAt(cell(tester, z.solution[0]));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Reprendre'), findsOneWidget);
    expect(find.text('1 sur ${z.n}'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('focusing a statement and striking it', (tester) async {
    await start(tester);
    await tester.tap(find.text('Ouvrir le dossier'), warnIfMissed: false);
    await tester.pumpAndSettle();
    final first = find.textContaining(z.clues.first.text, findRichText: true);
    expect(first, findsOneWidget);
    await tester.tap(find.byTooltip('Barrer ce t\u00e9moignage').first);
    await tester.pumpAndSettle();
    expect(store.progressOf(z).struck, {0});
    expect(find.text('1 barr\u00e9'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('on a phone the statements can be pulled up over the plan', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Ouvrir le dossier'));
    await tester.pumpAndSettle();
    final title = find.text('${z.clues.length} t\u00e9moignages');
    final plan = tester.getRect(find.byType(BoardView));
    expect(tester.getTopLeft(title).dy, greaterThan(plan.bottom));

    await tester.tap(find.byTooltip('Agrandir la liste'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, lessThan(plan.top + 48));
    expect(
      tester.getRect(find.byType(BoardView)),
      plan,
      reason: 'the plan stays in place behind the list',
    );

    // The system's back gesture lowers the list before it leaves the case.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, greaterThan(plan.bottom));

    // Pulling the header does the same as the button, and the cross tool frees the plan.
    await tester.fling(title, const Offset(0, -200), 1200);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, lessThan(plan.top + 48));
    await tester.tap(find.text('Croix'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, greaterThan(plan.bottom));
    await finish(tester);
  });

  testWidgets('the settings fit a small phone on its side', (tester) async {
    await start(tester);
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('R\u00e9glages'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Effacer toute la progression'),
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await finish(tester);
  });
}
