import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../model/progress.dart';
import '../model/puzzle.dart';
import 'game_screen.dart';
import 'plan_painter.dart';
import 'sheets.dart';
import 'theme.dart';

/// The list of cases, with the one to pick up next at the top.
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
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final next = store.nextCase;
          final solved = store.solvedCount, total = store.puzzles.length;
          return SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 8, 0),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Sans Alibi', style: t.displaySmall),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Une maison, une victime, un seul coupable.',
                                    style: t.bodyMedium!.copyWith(
                                      color: Palette.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Comment jouer',
                              onPressed: () => showRules(context),
                              icon: const Icon(Icons.help_outline_rounded),
                            ),
                            IconButton(
                              tooltip: 'R\u00e9glages',
                              onPressed: () => showOptions(
                                context,
                                store,
                                offerFullReset: true,
                              ),
                              icon: const Icon(Icons.tune_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: next == null
                            ? _AllSolved(total: total)
                            : _NextCase(
                                puzzle: next,
                                progress: store.progressOf(next),
                                solved: solved,
                                total: total,
                                onTap: () => _open(context, next),
                              ),
                      ),
                    ),
                    for (final level in Level.values) ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 28, 20, 10),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: Palette.level(level),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(level.label, style: t.titleLarge),
                              const Spacer(),
                              Text(
                                '${store.puzzles.where((z) => z.level == level && store.progressOf(z).solved).length}'
                                ' sur ${store.puzzles.where((z) => z.level == level).length}',
                                style: t.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList.list(
                          children: [
                            for (final z in store.puzzles.where(
                              (z) => z.level == level,
                            ))
                              _CaseRow(
                                puzzle: z,
                                progress: store.progressOf(z),
                                onTap: () => _open(context, z),
                              ),
                          ],
                        ),
                      ),
                    ],
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 28 + MediaQuery.paddingOf(context).bottom,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A small drawing of a case's floor plan.
class PlanThumbnail extends StatelessWidget {
  const PlanThumbnail(this.puzzle, {super.key, required this.size});
  final Puzzle puzzle;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: PlanPainter(puzzle: puzzle, detailed: false),
        ),
      ),
    );
  }
}

class _NextCase extends StatelessWidget {
  const _NextCase({
    required this.puzzle,
    required this.progress,
    required this.solved,
    required this.total,
    required this.onTap,
  });

  final Puzzle puzzle;
  final CaseProgress progress;
  final int solved;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: Palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Palette.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  PlanThumbnail(puzzle, size: 84),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          progress.started
                              ? 'ENQU\u00caTE EN COURS'
                              : 'PROCHAINE AFFAIRE',
                          style: t.labelSmall!.copyWith(
                            color: Palette.brass,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(puzzle.caseTitle, style: t.headlineSmall),
                        const SizedBox(height: 4),
                        Text(_summary(puzzle), style: t.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              IgnorePointer(
                child: FilledButton(
                  onPressed: () {},
                  child: Text(
                    progress.started ? 'Reprendre' : 'Ouvrir le dossier',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: solved / total,
                  minHeight: 6,
                  backgroundColor: Palette.raised,
                  color: Palette.brass,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                solved == 0
                    ? '$total affaires vous attendent'
                    : '$solved sur $total affaires class\u00e9es',
                style: t.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllSolved extends StatelessWidget {
  const _AllSolved({required this.total});
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Palette.brass.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Toutes les affaires sont class\u00e9es',
            style: t.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Les $total dossiers sont r\u00e9solus. Vous pouvez rouvrir n\u2019importe lequel ci-dessous.',
            style: t.bodyMedium!.copyWith(color: Palette.muted),
          ),
        ],
      ),
    );
  }
}

String _summary(Puzzle z) =>
    'Affaire ${z.id}  \u00b7  ${z.sizeLabel}  \u00b7  ${z.clues.length} indices';

class _CaseRow extends StatelessWidget {
  const _CaseRow({
    required this.puzzle,
    required this.progress,
    required this.onTap,
  });

  final Puzzle puzzle;
  final CaseProgress progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            child: Row(
              children: [
                PlanThumbnail(puzzle, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        puzzle.caseTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _summary(puzzle),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (progress.solved)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Palette.brass,
                        size: 22,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatDuration(progress.seconds),
                        style: t.bodySmall!.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  )
                else if (progress.started)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Palette.brass.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Text(
                      '${progress.positions.length} sur ${puzzle.n}',
                      style: t.labelMedium!.copyWith(color: Palette.brass),
                    ),
                  )
                else
                  const Icon(Icons.chevron_right_rounded, color: Palette.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
