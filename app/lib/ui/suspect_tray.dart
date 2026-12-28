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

  /// The width each of [count] people has in a row of [width].
  static double _slotFor(double width, int count) =>
      math.min(width / count, 68.0);
  static double _sizeFor(double slot) => math.min(slot - 8, 44.0);

  // The longest name sets the size of all of them.
  static double _nameSizeFor(double slot) => (slot * 0.205).clamp(9.0, 12.0);

  /// The height of the row, known ahead so that the statements can slide over it.
  static double heightFor(double width, int count) {
    final slot = _slotFor(width, count);
    return (_sizeFor(slot) + _nameSizeFor(slot) * 1.2 + 17).ceilToDouble();
  }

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
            final slot = _slotFor(constraints.maxWidth, people.length);
            final size = _sizeFor(slot);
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

  /// The width each person has in the row.
  final double slot;

  @override
  Widget build(BuildContext context) {
    final who = game.puzzle.people[person];
    final noted = game.notedCell;
    // While a cell is being noted, the tray shows who is a candidate for it.
    final selected = noted != null
        ? game.isNoted(noted, person)
        : game.selected == person;
    final cell = game.positions[person];
    final colors = context.colors;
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.fromLTRB(1, 6, 1, 5),
          decoration: BoxDecoration(
            color: selected
                ? colors.secondary
                : colors.secondary.withValues(alpha: 0),
            borderRadius: rounded,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Someone who is out on the plan leaves an empty slot behind.
              PersonToken(
                who,
                size: size,
                emptySlot: (cell != null && !selected) || carried
                    ? colors.outline
                    : null,
              ),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: context.text.labelMedium!.copyWith(
                    fontSize: SuspectTray._nameSizeFor(slot),
                    color: selected
                        ? colors.onSecondary
                        : cell != null
                        ? colors.onSurfaceVariant
                        : colors.onSurface,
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
