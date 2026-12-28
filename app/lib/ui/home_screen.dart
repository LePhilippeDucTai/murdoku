import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../model/progress.dart';
import '../model/puzzle.dart';
import 'busy_label.dart';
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
              _InventedCases(store: store, onOpen: (z) => _open(context, z)),
              for (final level in {for (final z in store.puzzles) z.level})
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
                          'Toutes les affaires sont classées. Inventez-en une '
                          'nouvelle, ou rouvrez n’importe laquelle.',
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

/// The title of a group of cases, with how far the player has got on its right.
class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title, this.count);
  final String title;
  final String count;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: context.text.titleLarge)),
      Text(count, style: context.text.bodySmall),
    ],
  );
}

/// Endless play: a button per level invents a case, and the latest ones stay at hand below.
class _InventedCases extends StatefulWidget {
  const _InventedCases({required this.store, required this.onOpen});

  final Store store;
  final void Function(Puzzle) onOpen;

  @override
  State<_InventedCases> createState() => _InventedCasesState();
}

class _InventedCasesState extends State<_InventedCases> {
  /// The level of the case being invented.
  Level? _inventing;

  Future<void> _invent(Level level) async {
    setState(() => _inventing = level);
    try {
      final z = await widget.store.invent(level);
      if (mounted) widget.onOpen(z);
    } finally {
      if (mounted) setState(() => _inventing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final solved = store.inventedSolved;
    return _Column(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _GroupTitle('Affaires inédites', switch (solved) {
                    0 => '',
                    1 => '1 classée',
                    _ => '$solved classées',
                  }),
                  const SizedBox(height: 4),
                  Text(
                    'À volonté, du 5×5 facile au 10×10 expert.',
                    style: context.text.bodyMedium!.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final level in Level.values) ...[
                        if (level != Level.values.first)
                          const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _inventing == null
                                ? () => _invent(level)
                                : null,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),
                            child: BusyLabel(
                              level.label,
                              busy: _inventing == level,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (store.invented.isNotEmpty) const SizedBox(height: 8),
            _CaseGrid(
              cases: store.invented,
              store: store,
              onOpen: widget.onOpen,
            ),
          ],
        ),
      ),
    );
  }
}

/// The cases of a level that come with the app.
class _LevelCases extends StatelessWidget {
  const _LevelCases({
    required this.level,
    required this.store,
    required this.onOpen,
  });

  final Level level;
  final Store store;
  final void Function(Puzzle) onOpen;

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
              child: _GroupTitle(level.label, '$solved sur ${cases.length}'),
            ),
            const SizedBox(height: 6),
            _CaseGrid(cases: cases, store: store, onOpen: onOpen),
          ],
        ),
      ),
    );
  }
}

/// Cases as small plans, five to a row.
class _CaseGrid extends StatelessWidget {
  const _CaseGrid({
    required this.cases,
    required this.store,
    required this.onOpen,
  });

  final List<Puzzle> cases;
  final Store store;
  final void Function(Puzzle) onOpen;

  static const _perRow = 5;

  @override
  Widget build(BuildContext context) => Column(
    children: [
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
  );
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
