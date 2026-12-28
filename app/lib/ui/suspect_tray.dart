import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/game_controller.dart';
import 'board_view.dart';
import 'person_token.dart';
import 'theme.dart';

/// Everyone who was in the house, in a row under the plan. Tap to pick someone, or drag them
/// straight onto the plan.
class SuspectTray extends StatelessWidget {
  const SuspectTray({super.key, required this.game, required this.drag});

  final GameController game;
  final DragState drag;

  @override
  Widget build(BuildContext context) {
    final people = game.puzzle.people;
    // The victim first, then the suspects in alphabetical order, whatever the case.
    final order = [
      game.puzzle.victim,
      for (var p = 0; p < people.length; p++)
        if (p != game.puzzle.victim) p,
    ];
    return ListenableBuilder(
      listenable: Listenable.merge([game, drag]),
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final slot = math.min(constraints.maxWidth / people.length, 64.0);
            final size = math.min(slot - 8, 44.0);
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final p in order)
                  SizedBox(
                    width: slot,
                    child: _Suspect(
                      game: game,
                      drag: drag,
                      person: p,
                      size: size,
                      slot: slot,
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Suspect extends StatelessWidget {
  const _Suspect({
    required this.game,
    required this.drag,
    required this.person,
    required this.size,
    required this.slot,
  });

  final GameController game;
  final DragState drag;
  final int person;
  final double size;
  final double slot;

  @override
  Widget build(BuildContext context) {
    final who = game.puzzle.people[person];
    final selected = game.selected == person;
    final cell = game.positions[person];
    final carried = drag.person == person;
    final name = who.isVictim ? 'Victime' : who.firstName;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${who.name}${who.isVictim ? ', la victime' : ''}, ${cell == null ? '\u00e0 placer' : 'en ${game.puzzle.cellName(cell)}'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => game.select(person),
        onPanStart: (d) =>
            drag.start(person, d.globalPosition, fromBoard: false),
        onPanUpdate: (d) => drag.update(d.globalPosition),
        onPanEnd: (_) => drag.end(),
        onPanCancel: drag.cancel,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutBack,
                scale: selected ? 1.12 : 1,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 160),
                  opacity: carried
                      ? 0.25
                      : (cell != null && !selected ? 0.38 : 1),
                  child: PersonToken(
                    who,
                    size: size,
                    ring: selected ? TokenRing.selected : TokenRing.none,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: Fonts.body,
                      fontSize: (slot * 0.215).clamp(9.0, 11.5),
                      height: 1.1,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? Palette.brass
                          : (cell != null
                                ? Palette.muted.withValues(alpha: 0.7)
                                : Palette.text),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
