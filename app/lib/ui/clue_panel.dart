import 'package:material_ui/material_ui.dart';

import '../game/game_controller.dart';
import '../model/puzzle.dart';
import 'person_token.dart';
import 'theme.dart';

/// The statements of the case. A tap shows on the plan what a clue allows; the tick on the
/// right strikes it through once it has been used.
///
/// On a phone the list shares the height with the plan. Its header pulls it up to the full
/// height, and the plan then shows through it.
class CluePanel extends StatefulWidget {
  const CluePanel({super.key, required this.game, this.expansion});

  final GameController game;

  /// Set on a phone, where the list can be pulled up over the plan.
  final PanelExpansion? expansion;

  @override
  State<CluePanel> createState() => _CluePanelState();
}

/// How far the list is pulled up over the plan, from 0 to 1, and how it moves.
class PanelExpansion {
  const PanelExpansion({
    required this.position,
    required this.onToggle,
    required this.onDrag,
    required this.onRelease,
  });

  final Animation<double> position;
  final VoidCallback onToggle;

  /// The finger moved down by this many pixels, or up when negative.
  final ValueChanged<double> onDrag;

  /// The finger left the header, at this vertical speed.
  final ValueChanged<double> onRelease;
}

class _CluePanelState extends State<CluePanel> {
  late final List<GlobalKey> _keys = [
    for (final _ in widget.game.puzzle.clues) GlobalKey(),
  ];
  int? _lastSelected;
  int? _lastFocused;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_followSelection);
  }

  @override
  void dispose() {
    widget.game.removeListener(_followSelection);
    super.dispose();
  }

  /// Brings into view the first clue about the person just picked, and the clue just focused
  /// when the edge of the list cuts it.
  void _followSelection() {
    final game = widget.game;
    final focused = game.focusedClue;
    if (focused != _lastFocused) {
      _lastFocused = focused;
      if (focused != null) _reveal(focused, onlyIfCut: true);
    }
    final selected = game.selected;
    if (selected == _lastSelected) return;
    _lastSelected = selected;
    if (selected == null) return;
    final first = game.puzzle.clues.indexWhere((c) => c.involves(selected));
    if (first >= 0) _reveal(first);
  }

  void _reveal(int clue, {bool onlyIfCut = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[clue].currentContext;
      if (target == null || !mounted) return;
      final duration = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260);
      if (!onlyIfCut) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.05,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
        return;
      }
      // Each policy moves the list only when the row sticks out on that side.
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ]) {
        Scrollable.ensureVisible(
          target,
          alignmentPolicy: policy,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final puzzle = game.puzzle;
    final position = widget.expansion?.position;
    return ListenableBuilder(
      listenable: Listenable.merge([game, position]),
      builder: (context, _) {
        // Pulled up, the list is there to be read, over a plan: nothing in it fades.
        final reading = position != null && position.value > 0.5;
        final struck = game.progress.struck.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              expansion: widget.expansion,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 120),
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, ?current],
                ),
                child: game.message != null
                    ? _Message(game.message!, key: ValueKey(game.message!.text))
                    : Row(
                        key: const ValueKey('title'),
                        children: [
                          Expanded(
                            child: Text(
                              '${puzzle.clues.length} témoignages',
                              style: context.text.titleMedium!.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (struck > 0)
                            Text(
                              struck == 1 ? '1 barré' : '$struck barrés',
                              style: context.text.bodySmall,
                            ),
                        ],
                      ),
              ),
            ),
            const Divider(),
            Expanded(
              // Not a lazy list: every row must exist for the panel to scroll to any of them.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                child: Column(
                  children: [
                    for (var k = 0; k < puzzle.clues.length; k++)
                      _ClueRow(
                        key: _keys[k],
                        puzzle: puzzle,
                        clue: puzzle.clues[k],
                        struck: game.progress.struck.contains(k),
                        focused: game.focusedClue == k,
                        faded:
                            !reading &&
                            game.selected != null &&
                            game.focusedClue != k &&
                            !puzzle.clues[k].involves(game.selected!),
                        onTap: () => game.focusClue(k),
                        onStrike: () => game.toggleStruck(k),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The title of the list, or the message that stands in for it. Its height is fixed, so that a
/// message never moves the list.
class _Header extends StatelessWidget {
  const _Header({required this.expansion, required this.child});
  final PanelExpansion? expansion;
  final Widget child;

  static const height = 48.0;

  @override
  Widget build(BuildContext context) {
    final expansion = this.expansion;
    if (expansion == null) {
      return Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.centerLeft,
        child: child,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: expansion.onToggle,
      onVerticalDragUpdate: (d) => expansion.onDrag(d.delta.dy),
      onVerticalDragEnd: (d) => expansion.onRelease(d.primaryVelocity ?? 0),
      child: Container(
        height: height,
        color: context.colors.surface,
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                width: 32,
                height: 4,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(
                  color: context.colors.outline,
                  borderRadius: const BorderRadius.all(Radius.circular(2)),
                ),
              ),
            ),
            Positioned.fill(
              top: 6,
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Expanded(child: child),
                  AnimatedBuilder(
                    animation: expansion.position,
                    builder: (context, _) {
                      final open = expansion.position.value > 0.5;
                      return IconButton(
                        tooltip: open
                            ? 'Réduire la liste'
                            : 'Agrandir la liste',
                        onPressed: expansion.onToggle,
                        icon: Icon(
                          open ? Icons.expand_more : Icons.expand_less,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {super.key});
  final GameMessage message;

  @override
  Widget build(BuildContext context) {
    final color = message.tone == Tone.bad
        ? context.colors.error
        : context.colors.onSurface;
    final icon = switch (message.tone) {
      Tone.neutral => Icons.info_outline,
      Tone.good => Icons.check,
      Tone.bad => Icons.error_outline,
    };
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleSmall!.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClueRow extends StatelessWidget {
  const _ClueRow({
    super.key,
    required this.puzzle,
    required this.clue,
    required this.struck,
    required this.focused,
    required this.faded,
    required this.onTap,
    required this.onStrike,
  });

  final Puzzle puzzle;
  final Clue clue;
  final bool struck;
  final bool focused;
  final bool faded;
  final VoidCallback onTap;
  final VoidCallback onStrike;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = focused
        ? colors.onSecondary
        : struck
        ? colors.onSurfaceVariant
        : colors.onSurface;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: faded ? 0.4 : 1,
      child: Material(
        color: focused ? colors.secondary : Colors.transparent,
        borderRadius: rounded,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onStrike,
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Row(
              children: [
                PersonToken(
                  puzzle.people[clue.p],
                  size: 26,
                  emptySlot: struck ? color : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text.rich(
                      TextSpan(children: _emphasiseNames(clue.text, puzzle)),
                      style: context.text.bodyMedium!.copyWith(
                        color: color,
                        decoration: struck ? TextDecoration.lineThrough : null,
                        decorationColor: color,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onStrike,
                  tooltip: struck
                      ? 'Rétablir ce témoignage'
                      : 'Barrer ce témoignage',
                  icon: Icon(
                    struck
                        ? Icons.check_box_outlined
                        : Icons.check_box_outline_blank,
                    size: 22,
                    color: focused || struck ? color : colors.outline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Splits a clue so that the names of the people stand out in semi-bold.
List<TextSpan> _emphasiseNames(String text, Puzzle puzzle) {
  final names = [for (final p in puzzle.people) p.name]
    ..sort((a, b) => b.length - a.length);
  final pattern = RegExp(names.map(RegExp.escape).join('|'));
  final spans = <TextSpan>[];
  var from = 0;
  for (final m in pattern.allMatches(text)) {
    if (m.start > from) {
      spans.add(TextSpan(text: text.substring(from, m.start)));
    }
    spans.add(
      TextSpan(
        text: m[0],
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
    from = m.end;
  }
  if (from < text.length) spans.add(TextSpan(text: text.substring(from)));
  return spans;
}
