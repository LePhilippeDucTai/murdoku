import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sans_alibi/data/store.dart';
import 'package:sans_alibi/game/game_controller.dart';
import 'package:sans_alibi/generator/deduction.dart';
import 'package:sans_alibi/generator/generator.dart';
import 'package:sans_alibi/generator/wording.dart';
import 'package:sans_alibi/model/progress.dart';
import 'package:sans_alibi/model/puzzle.dart';
import 'package:sans_alibi/model/rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'solutions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final puzzles = Puzzle.listFromJson(
    File('assets/puzzles.json').readAsStringSync(),
  );

  test('clues are worded as in the cases of the app', () {
    for (final z in puzzles) {
      for (final c in z.clues) {
        expect(
          wordClue(
            z,
            c.type,
            c.p,
            q: c.q,
            value: c.value,
            furniture: c.furniture,
          ),
          c.text,
        );
      }
    }
  });

  test('the cases of the app ask for the reasoning of their level', () {
    for (final z in puzzles) {
      final deduction = Deduction(z);
      final rules = [for (final c in z.clues) Rule(z, c)];
      // Expert asks for the same reasoning as hard: only the plan is larger.
      for (final level in [Level.easy, Level.medium, Level.hard]) {
        expect(
          deduction.suits(rules, level),
          level == z.level,
          reason: 'case ${z.id} as ${level.label}',
        );
      }
    }
  });

  for (final level in Level.values) {
    test('invented cases are sound, ${level.label}', () {
      final generator = CaseGenerator(Random(level.index));
      for (var i = 0; i < 12; i++) {
        final z = generator.invent(level, id: i);
        expect(z.level, level);
        expect(z.n > 8, level == Level.expert);
        expect(
          isSolution(z, {for (var p = 0; p < z.n; p++) p: z.solution[p]}),
          isTrue,
        );
        final room = z.roomOf[z.solution[z.victim]];
        expect(z.roomOf[z.solution[z.murderer]], room);
        expect(z.people[z.victim].isVictim, isTrue);
        expect(z.people.map((p) => p.initial).toSet(), hasLength(z.n));

        expect(countSolutions(z), 1);
        for (final (k, clue) in z.clues.indexed) {
          expect(
            countSolutions(z, without: k, victimRule: true),
            2,
            reason: clue.text,
          );
        }
        expect(
          Deduction(z).suits([for (final c in z.clues) Rule(z, c)], level),
          isTrue,
        );
      }
    });
  }

  test('a case is the same once saved and read again', () {
    final z = CaseGenerator(Random(5)).invent(Level.hard, id: 1001);
    final source = jsonEncode(z);
    expect(
      jsonEncode(Puzzle.fromJson(jsonDecode(source) as Map<String, dynamic>)),
      source,
    );
  });

  test('a victim bears a new name while some are left', () {
    final taken = <String>{};
    final generator = CaseGenerator(Random(3));
    for (var i = 0; i < 40; i++) {
      final z = generator.invent(Level.easy, id: i, taken: taken);
      expect(taken.add(z.people[z.victim].lastName), isTrue);
    }
  });

  test('a case can be invented in the background', () async {
    final z = await inventInBackground(Level.medium, 1001, const {});
    expect(z.id, 1001);
    expect(z.level, Level.medium);
  });

  group('the store', () {
    late SharedPreferences prefs;
    late Store store;
    final generator = CaseGenerator(Random(1));
    Future<Puzzle> inventor(Level level, int id, Set<String> taken) async =>
        generator.invent(level, id: id, taken: taken);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      store = Store(prefs, puzzles, inventor: inventor);
    });

    void place(Puzzle z) {
      store.progressOf(z).positions[0] = z.solution[0];
      store.saveProgress(z);
    }

    void solve(Puzzle z) {
      final game = GameController(store, z);
      for (var p = 0; p < z.n; p++) {
        game.place(p, z.solution[p]);
      }
      expect(game.accuse(z.murderer), isTrue);
    }

    test('keeps an invented case and its progress', () async {
      final z = await store.invent(Level.easy);
      place(z);
      store.lastCase = z;

      final reopened = Store(prefs, puzzles, inventor: inventor);
      expect(reopened.invented.single.caseTitle, z.caseTitle);
      expect(reopened.progressOf(reopened.invented.single).positions, {
        0: z.solution[0],
      });
      expect(reopened.nextCase!.id, z.id);
      expect((await reopened.invent(Level.easy)).id, isNot(z.id));
    });

    test(
      'a case with missing statements gets them, and keeps its progress',
      () async {
        final sound = [
          for (var id = 1001; id < 1004; id++)
            generator.invent(Level.medium, id: id),
        ];
        final z = sound.first.withClues(sound.first.clues.sublist(1));
        final solved = sound[1].withClues(sound[1].clues.sublist(1));
        expect(countSolutions(z), 2);
        prefs.setString('invented', jsonEncode([z, solved, sound[2]]));
        prefs.setString(
          'case.${z.id}',
          (CaseProgress()..positions[0] = z.solution[0]).encode(),
        );
        prefs.setString(
          'case.${solved.id}',
          (CaseProgress()..solved = true).encode(),
        );

        Store.mendInvented(prefs);
        final mended = Store(prefs, puzzles, inventor: inventor);
        expect(countSolutions(mended.invented.first), 1);
        expect(mended.invented.first.solution, z.solution);
        expect(mended.progressOf(mended.invented.first).positions, {
          0: z.solution[0],
        });
        List<String> texts(Puzzle z) => [for (final c in z.clues) c.text];
        expect(texts(mended.invented[1]), texts(solved), reason: 'is over');
        expect(texts(mended.invented[2]), texts(sound[2]), reason: 'was sound');
      },
    );

    test('a case that was never started gives way to the next', () async {
      final unopened = await store.invent(Level.easy);
      final started = await store.invent(Level.easy);
      expect(store.invented, [started]);
      place(started);
      final latest = await store.invent(Level.easy);
      expect(store.invented, [latest, started]);

      // Its screen closing afterwards must not bring its save back.
      store.saveProgress(unopened);
      expect(prefs.getKeys(), isNot(contains('case.${unopened.id}')));
    });

    test('old solved cases are forgotten, never those in progress', () async {
      final ongoing = await store.invent(Level.easy);
      place(ongoing);
      final first = await store.invent(Level.easy);
      solve(first);
      for (var i = 0; i < 11; i++) {
        solve(await store.invent(Level.easy));
      }
      expect(store.invented, hasLength(10));
      expect(store.invented, contains(ongoing));
      expect(store.invented, isNot(contains(first)));
      expect(prefs.getKeys(), isNot(contains('case.${first.id}')));
      expect(store.inventedSolved, 12);
      expect(store.solvedCount, 0, reason: 'counted apart from the thirty');

      store.resetProgress(store.invented.first);
      expect(store.inventedSolved, 11);
      store.resetEverything();
      expect(store.invented, isEmpty);
      expect(store.inventedSolved, 0);
      expect(prefs.getKeys().where((k) => k.startsWith('case.')), isEmpty);
    });
  });
}
