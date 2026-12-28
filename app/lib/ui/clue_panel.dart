import 'package:material_ui/material_ui.dart';

import '../game/game_controller.dart';
import '../model/puzzle.dart';
import 'person_token.dart';
import 'theme.dart';

/// The statements of the case. A tap shows on the plan what a clue allows; the tick on the
/// right strikes it through once it has been used.
class CluePanel extends StatefulWidget {
  const CluePanel({super.key, required this.game});

  final GameController game;

  @override
  State<CluePanel> createState() => _CluePanelState();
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
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final struck = game.progress.struck.length;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Palette.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A fixed height, so that a message replacing the title never moves the list.
                Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, ?current],
                    ),
                    child: game.message != null
                        ? _Message(
                            game.message!,
                            key: ValueKey(game.message!.text),
                          )
                        : Row(
                            key: const ValueKey('title'),
                            children: [
                              Text(
                                'T\u00e9moignages',
                                style: theme.textTheme.titleSmall!.copyWith(
                                  color: Palette.brass,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                struck == 0
                                    ? '${puzzle.clues.length} indices'
                                    : '$struck sur ${puzzle.clues.length} barr\u00e9s',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                  ),
                ),
                const Divider(),
                Expanded(
                  // Not a lazy list: every row must exist for the panel to scroll to any of them.
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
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
                                game.selected != null &&
                                !puzzle.clues[k].involves(game.selected!),
                            onTap: () => game.focusClue(k),
                            onStrike: () => game.toggleStruck(k),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {super.key});
  final GameMessage message;

  @override
  Widget build(BuildContext context) {
    final color = switch (message.tone) {
      Tone.neutral => Palette.text,
      Tone.good => Palette.good,
      Tone.bad => Palette.bad,
    };
    final icon = switch (message.tone) {
      Tone.neutral => Icons.info_outline_rounded,
      Tone.good => Icons.check_circle_outline_rounded,
      Tone.bad => Icons.error_outline_rounded,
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
              style: Theme.of(context).textTheme.titleSmall!
                  .copyWith(color: color, fontSize: 13.5, height: 1.2),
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
    final style = Theme.of(context).textTheme.bodyMedium!.copyWith(
      decoration: struck ? TextDecoration.lineThrough : null,
      decorationColor: Palette.muted,
      color: struck ? Palette.muted : Palette.text,
    );
    final second = clue.q;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: struck ? 0.55 : (faded ? 0.38 : 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: focused
              ? Palette.brass.withValues(alpha: 0.14)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: focused
                  ? Palette.brass.withValues(alpha: 0.7)
                  : Colors.transparent,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onStrike,
            child: Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: second == null ? 26 : 42,
                    height: 26,
                    child: Stack(
                      children: [
                        if (second != null)
                          Positioned(
                            left: 16,
                            child: PersonToken(puzzle.people[second], size: 26),
                          ),
                        PersonToken(puzzle.people[clue.p], size: 26),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text.rich(
                        TextSpan(children: _emphasiseNames(clue.text, puzzle)),
                        style: style,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onStrike,
                    tooltip: struck
                        ? 'R\u00e9tablir cet indice'
                        : 'Barrer cet indice',
                    icon: Icon(
                      struck
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: struck ? Palette.brass : Palette.outline,
                    ),
                  ),
                ],
              ),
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
