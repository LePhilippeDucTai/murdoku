import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../model/progress.dart';
import '../model/puzzle.dart';
import 'game_screen.dart';
import 'plan_painter.dart';
import 'sheets.dart';
import 'theme.dart';

/// The cover, with the case to pick up next, then every case as a small plan. A plan is blank
/// until its case is opened: the collection takes colour as the player goes through it.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.store});

  final Store store;

  void _open(BuildContext context, Puzzle z) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(store: store, puzzle: z),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => LayoutBuilder(
          builder: (context, box) {
            // A tablet on its side. A phone on its side is as wide, but too low for a tall cover.
            final beside = box.maxWidth >= 840 && box.maxHeight >= 600;
            final cover = _Cover(
              store: store,
              tall: beside,
              onOpen: (z) => _open(context, z),
            );
            final cases = [
              for (final level in Level.values)
                _LevelCases(
                  level: level,
                  store: store,
                  onOpen: (z) => _open(context, z),
                ),
            ];
            final bottom = 24 + MediaQuery.paddingOf(context).bottom;
            if (!beside) {
              return ListView(
                padding: EdgeInsets.only(bottom: bottom),
                children: [cover, ...cases],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 380, child: cover),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.only(
                      top: MediaQuery.paddingOf(context).top,
                      bottom: bottom,
                    ),
                    children: cases,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Keeps a line of content readable on a wide screen.
class _Column extends StatelessWidget {
  const _Column({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: child,
    ),
  );
}

class _Cover extends StatelessWidget {
  const _Cover({required this.store, required this.tall, required this.onOpen});

  final Store store;

  /// Whether the cover stands beside the cases instead of above them.
  final bool tall;
  final void Function(Puzzle) onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final ink = context.colors.onSecondaryContainer;
    final next = store.nextCase;
    final solved = store.solvedCount, total = store.puzzles.length;
    final header = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Sans Alibi',
                  style: t.displaySmall!.copyWith(color: ink),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                solved == 0
                    ? '$total affaires vous attendent'
                    : '$solved sur $total affaires classées',
                style: t.bodyMedium!.copyWith(color: ink),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Comment jouer',
          color: ink,
          onPressed: () => showRules(context),
          icon: const Icon(Icons.help_outline),
        ),
        IconButton(
          tooltip: 'Réglages',
          color: ink,
          onPressed: () => showOptions(context, store, offerFullReset: true),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    );
    return ColoredBox(
      color: context.colors.secondaryContainer,
      child: SafeArea(
        bottom: false,
        right: !tall,
        child: _Column(
          child: SingleChildScrollView(
            primary: false,
            physics: tall ? null : const NeverScrollableScrollPhysics(),
            // The icons carry their own margin on the right.
            padding: const EdgeInsets.fromLTRB(16, 16, 0, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: header,
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: next == null
                      ? Text(
                          'Toutes les affaires sont classées. Vous pouvez '
                          'rouvrir n’importe laquelle.',
                          style: t.titleMedium!.copyWith(color: ink),
                        )
                      : _NextCase(
                          puzzle: next,
                          progress: store.progressOf(next),
                          tall: tall,
                          onOpen: () => onOpen(next),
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

class _NextCase extends StatelessWidget {
  const _NextCase({
    required this.puzzle,
    required this.progress,
    required this.tall,
    required this.onOpen,
  });

  final Puzzle puzzle;
  final CaseProgress progress;
  final bool tall;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final ink = context.colors.onSecondaryContainer;
    final plan = GestureDetector(
      onTap: onOpen,
      excludeFromSemantics: true,
      child: MiniPlan(puzzle, people: progress.positions),
    );
    final placed = progress.positions.length;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(puzzle.caseTitle, style: t.headlineSmall!.copyWith(color: ink)),
        const SizedBox(height: 4),
        Text(
          placed == 0
              ? '${puzzle.level.label}, ${puzzle.clues.length} témoignages'
              : '$placed ${placed == 1 ? 'personne placée' : 'personnes placées'} sur\u00a0${puzzle.n}',
          style: t.bodyMedium!.copyWith(color: ink),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: onOpen,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(progress.started ? 'Reprendre' : 'Ouvrir le dossier'),
          ),
        ),
      ],
    );
    if (tall) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [plan, const SizedBox(height: 16), details],
      );
    }
    return Row(
      children: [
        SizedBox(width: 136, child: plan),
        const SizedBox(width: 16),
        Expanded(child: details),
      ],
    );
  }
}

/// The ten cases of a level, five to a row.
class _LevelCases extends StatelessWidget {
  const _LevelCases({
    required this.level,
    required this.store,
    required this.onOpen,
  });

  final Level level;
  final Store store;
  final void Function(Puzzle) onOpen;

  static const _perRow = 5;

  @override
  Widget build(BuildContext context) {
    final cases = [
      for (final z in store.puzzles)
        if (z.level == level) z,
    ];
    final solved = cases.where((z) => store.progressOf(z).solved).length;
    return _Column(
      child: Padding(
        // The tiles carry a margin of 4 on each side.
        padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(level.label, style: context.text.titleLarge),
                  ),
                  Text(
                    '$solved sur ${cases.length}',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            for (var from = 0; from < cases.length; from += _perRow)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = from; i < from + _perRow; i++)
                    Expanded(
                      child: i < cases.length
                          ? _CaseTile(
                              puzzle: cases[i],
                              progress: store.progressOf(cases[i]),
                              onTap: () => onOpen(cases[i]),
                            )
                          : const SizedBox(),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _CaseTile extends StatelessWidget {
  const _CaseTile({
    required this.puzzle,
    required this.progress,
    required this.onTap,
  });

  final Puzzle puzzle;
  final CaseProgress progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final quiet = t.labelSmall!.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    final placed = '${progress.positions.length} sur ${puzzle.n}';
    final time = formatDuration(progress.seconds);
    return Semantics(
      button: true,
      label:
          '${puzzle.caseTitle}, ${puzzle.level.label}, ${puzzle.sizeLabel}, '
          '${progress.solved
              ? 'classée en $time'
              : progress.started
              ? 'en cours, $placed'
              : 'à ouvrir'}',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: rounded,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
            child: Column(
              children: [
                MiniPlan(
                  puzzle,
                  blank: !progress.started,
                  people: progress.positions,
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    puzzle.people[puzzle.victim].lastName,
                    style: t.labelMedium,
                  ),
                ),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: progress.solved
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check,
                              size: 13,
                              color: context.colors.onSurface,
                            ),
                            const SizedBox(width: 2),
                            Text(time, style: quiet),
                          ],
                        )
                      : Text(
                          progress.started ? placed : puzzle.sizeLabel,
                          style: quiet,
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
