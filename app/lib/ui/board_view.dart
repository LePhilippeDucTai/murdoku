import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/game_controller.dart';
import 'person_token.dart';
import 'plan_painter.dart';
import 'theme.dart';

/// A person being carried by the finger, from the tray or from a cell of the plan.
class DragState extends ChangeNotifier {
  DragState(this.game);

  final GameController game;

  /// Set by the plan: the cell under a point of the screen, if any.
  int? Function(Offset global)? cellAt;

  /// How far above the finger the carried badge floats, so that the finger does not hide it.
  double lift = 40;
  double tokenSize = 40;

  int? person;
  bool fromBoard = false;
  Offset position = Offset.zero;
  int? hoverCell;

  bool get active => person != null;

  /// Where the carried badge is drawn. The cell under it is the one that will receive it.
  Offset get tokenCenter => position - Offset(0, lift);

  void start(int person, Offset global, {required bool fromBoard}) {
    if (game.solved) return;
    this.person = person;
    this.fromBoard = fromBoard;
    game.store.tap();
    update(global);
  }

  void update(Offset global) {
    if (!active) return;
    position = global;
    final cell = cellAt?.call(tokenCenter);
    if (cell != hoverCell) {
      hoverCell = cell;
      if (cell != null) game.store.tick();
    }
    notifyListeners();
  }

  void end() {
    final p = person, cell = hoverCell, fromBoard = this.fromBoard;
    cancel();
    if (p == null) return;
    if (cell != null && !fromBoard && game.noting) {
      game.setNote(cell, p, true, remember: true);
    } else if (cell != null) {
      game.place(p, cell);
    } else if (fromBoard) {
      game.remove(p);
    }
  }

  void cancel() {
    person = null;
    hoverCell = null;
    notifyListeners();
  }
}

/// The floor plan with the people standing on it. Handles every touch on the plan.
class BoardView extends StatefulWidget {
  const BoardView({super.key, required this.game, required this.drag});

  final GameController game;
  final DragState drag;

  static const gutter = 18.0;

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView> {
  double _cell = 1;
  List<RoomName> _names = const [];

  /// Cells a room name runs over: whoever stands there stands lower, clear of the name.
  Set<int> _named = const {};

  /// While a finger paints crosses or notes: whether the stroke adds or clears them.
  bool? _painting;

  GameController get game => widget.game;

  @override
  void initState() {
    super.initState();
    widget.drag.cellAt = _cellAtGlobal;
  }

  @override
  void dispose() {
    if (widget.drag.cellAt == _cellAtGlobal) widget.drag.cellAt = null;
    super.dispose();
  }

  /// The cell at [p]. With [reach], a point just outside the plan still counts as its edge.
  int? _cellAt(Offset p, {double reach = 0}) {
    final n = game.puzzle.n;
    final x = (p.dx - BoardView.gutter) / _cell,
        y = (p.dy - BoardView.gutter) / _cell;
    if (x < -reach || y < -reach || x >= n + reach || y >= n + reach) {
      return null;
    }
    return y.floor().clamp(0, n - 1) * n + x.floor().clamp(0, n - 1);
  }

  int? _cellAtGlobal(Offset global) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return _cellAt(box.globalToLocal(global), reach: 0.45);
  }

  void _panStart(DragStartDetails d) {
    final cell = _cellAt(d.localPosition);
    if (cell == null || game.solved) return;
    final occupant = game.personAt(cell);
    if (game.crossing) {
      if (occupant != null || game.puzzle.isBlocked(cell)) return;
      _painting = !game.progress.marks.contains(cell);
      game.beginStroke();
      game.setMark(cell, _painting!);
    } else if (game.noting && game.selected != null && occupant == null) {
      if (game.puzzle.isBlocked(cell)) return;
      _painting = !game.isNoted(cell, game.selected!);
      game.beginStroke();
      game.setNote(cell, game.selected!, _painting!);
    } else if (occupant != null) {
      widget.drag.start(occupant, d.globalPosition, fromBoard: true);
    }
  }

  void _panUpdate(DragUpdateDetails d) {
    if (_painting != null) {
      final cell = _cellAt(d.localPosition);
      if (cell == null) return;
      final person = game.selected;
      if (game.crossing) {
        game.setMark(cell, _painting!);
      } else if (person != null) {
        game.setNote(cell, person, _painting!);
      }
    } else {
      widget.drag.update(d.globalPosition);
    }
  }

  void _panEnd() {
    _painting = null;
    widget.drag.end();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final puzzle = game.puzzle;
        final n = puzzle.n;
        final cell = (side - BoardView.gutter) / n;
        if (cell != _cell) {
          _cell = cell;
          _names = layoutRoomNames(puzzle, cell);
          _named = {for (final name in _names) ...name.cells};
        }
        widget.drag
          ..tokenSize = _cell * 0.86
          ..lift = math.max(36, _cell * 0.95);

        return ListenableBuilder(
          listenable: Listenable.merge([game, widget.drag]),
          builder: (context, _) {
            final drag = widget.drag;
            final conflicts = game.conflicts;
            final victimRoom = puzzle.roomOf[puzzle.solution[puzzle.victim]];
            final lit = game.solved
                ? {
                    for (var c = 0; c < puzzle.cellCount; c++)
                      if (puzzle.roomOf[c] == victimRoom) c,
                  }
                : game.highlightedCells;
            final tokenSize = _cell * tokenShare;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) {
                final cell = _cellAt(d.localPosition);
                if (cell != null) game.tapCell(cell);
              },
              onLongPressStart: (d) {
                final cell = _cellAt(d.localPosition);
                if (cell != null) game.longPressCell(cell);
              },
              onPanStart: _panStart,
              onPanUpdate: _panUpdate,
              onPanEnd: (_) => _panEnd(),
              onPanCancel: () {
                _painting = null;
                widget.drag.cancel();
              },
              child: SizedBox.square(
                dimension: side,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: PlanPainter(
                          puzzle: puzzle,
                          style: PlanStyle.of(context),
                          gutter: BoardView.gutter,
                          names: _names,
                          marks: game.progress.marks,
                          notes: game.solved ? const {} : game.openNotes,
                          notedCell: game.notedCell,
                          shaded: lit == null ? game.shadedCells : const {},
                          highlighted: lit,
                          spotlight: !game.solved,
                          clashes: game.clashes,
                          dropCell: drag.hoverCell,
                          dropAllowed:
                              drag.hoverCell == null ||
                              !puzzle.isBlocked(drag.hoverCell!),
                        ),
                      ),
                    ),
                    if (game.refusedCell != null)
                      Positioned(
                        key: ValueKey('refusal-${game.refusals}'),
                        left:
                            BoardView.gutter +
                            puzzle.colOf(game.refusedCell!) * _cell,
                        top:
                            BoardView.gutter +
                            puzzle.rowOf(game.refusedCell!) * _cell,
                        width: _cell,
                        height: _cell,
                        child: const _Refusal(),
                      ),
                    for (final entry in game.positions.entries)
                      AnimatedPositioned(
                        key: ValueKey('person-${entry.key}'),
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        left:
                            BoardView.gutter +
                            puzzle.colOf(entry.value) * _cell,
                        top:
                            BoardView.gutter +
                            puzzle.rowOf(entry.value) * _cell,
                        width: _cell,
                        height: _cell,
                        child: IgnorePointer(
                          child: Semantics(
                            label:
                                '${puzzle.people[entry.key].name} en ${puzzle.cellName(entry.value)}',
                            child: Align(
                              alignment: Alignment(
                                0,
                                _named.contains(entry.value)
                                    ? tokenDrop / ((1 - tokenShare) / 2)
                                    : 0,
                              ),
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 120),
                                opacity: drag.person == entry.key ? 0.25 : 1,
                                child: _PopIn(
                                  child: PersonToken(
                                    puzzle.people[entry.key],
                                    size: tokenSize,
                                    ring:
                                        conflicts.contains(entry.key) ||
                                            game.wrongPeople.contains(entry.key)
                                        ? TokenRing.error
                                        : game.selected == entry.key ||
                                              (game.solved &&
                                                  entry.key == puzzle.murderer)
                                        ? TokenRing.selected
                                        : TokenRing.none,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Scales its child up from small when it first appears, with a slight overshoot.
class _PopIn extends StatelessWidget {
  const _PopIn({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.55, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: child,
    );
  }
}

/// A short red flash and shake on a cell that cannot be used.
class _Refusal extends StatelessWidget {
  const _Refusal();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 420),
        builder: (context, t, _) {
          final shake = math.sin(t * math.pi * 5) * (1 - t) * 4;
          return Transform.translate(
            offset: Offset(shake, 0),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Palette.error.withValues(alpha: 0.45 * (1 - t)),
                  border: Border.all(
                    color: Palette.error.withValues(alpha: 1 - t),
                    width: 2.5,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
