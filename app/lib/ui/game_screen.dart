import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../game/game_controller.dart';
import '../model/progress.dart';
import '../model/puzzle.dart';
import 'board_view.dart';
import 'clue_panel.dart';
import 'person_token.dart';
import 'sheets.dart';
import 'suspect_tray.dart';
import 'theme.dart';

/// One case: the plan, the people to place, the statements and the tools.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.store, required this.puzzle});

  final Store store;
  final Puzzle puzzle;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final GameController game = GameController(widget.store, widget.puzzle);
  late final DragState drag = DragState(game);
  final GlobalKey _stage = GlobalKey();
  Timer? _timer;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    widget.store.lastCase = widget.puzzle;
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_foreground) game.addSecond();
    });
    if (!widget.store.seenRules) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.store.markRulesSeen();
        showRules(context);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The clock only runs while the player is looking at the case.
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) game.saveNow();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    game.saveNow();
    drag.dispose();
    game.dispose();
    super.dispose();
  }

  /// The case to move on to: the next unsolved one after this, wrapping around.
  Puzzle? get _nextCase {
    final all = widget.store.puzzles;
    final here = all.indexOf(widget.puzzle);
    for (var i = 1; i < all.length; i++) {
      final z = all[(here + i) % all.length];
      if (!widget.store.progressOf(z).solved) return z;
    }
    return null;
  }

  Future<void> _check() async {
    if (!game.check()) return;
    final found = await showAccusation(context, game);
    if (found && mounted) await _close();
  }

  Future<void> _close() async {
    final next = _nextCase;
    final choice = await showSolved(context, game, hasNext: next != null);
    if (choice == SolvedChoice.next && next != null && mounted) _open(next);
  }

  void _open(Puzzle z) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(store: widget.store, puzzle: z),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final puzzle = widget.puzzle;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([game.clock, widget.store]),
              builder: (context, _) => Text(
                [
                  'AFFAIRE ${puzzle.id}',
                  puzzle.level.label.toUpperCase(),
                  if (widget.store.showClock) formatDuration(game.clock.value),
                ].join('  \u00b7  '),
                style: t.labelSmall!.copyWith(
                  color: Palette.muted,
                  letterSpacing: 0.8,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(puzzle.caseTitle, style: t.titleLarge),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Comment jouer',
            onPressed: () => showRules(context),
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            tooltip: 'R\u00e9glages',
            onPressed: () =>
                showOptions(context, widget.store, onRestart: game.reset),
            icon: const Icon(Icons.tune_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Stack(
          key: _stage,
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, box) =>
                    box.maxWidth >= 640 && box.maxWidth > box.maxHeight * 1.15
                    ? _wide(box.biggest)
                    : _tall(box.biggest),
              ),
            ),
            _CarriedToken(drag: drag, stage: _stage),
          ],
        ),
      ),
    );
  }

  /// Phone, upright: everything stacked, the plan and the statements visible together.
  Widget _tall(Size size) {
    const below =
        78.0 + 72.0 + 124.0; // tray, tools, and two statements at least
    final side = math.min(
      size.width - 14,
      math.max(220.0, size.height - below),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: SizedBox.square(
            dimension: side,
            child: BoardView(game: game, drag: drag),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 2),
          child: SuspectTray(game: game, drag: drag),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
            child: CluePanel(game: game),
          ),
        ),
        _Tools(
          game: game,
          onCheck: _check,
          onNext: _nextCase == null ? null : () => _open(_nextCase!),
          onReview: _close,
        ),
      ],
    );
  }

  /// Tablet or phone on its side: the plan on the left, the rest on the right.
  Widget _wide(Size size) {
    final side = math.min(size.height - 12, size.width * 0.56);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, right: 10),
          child: SizedBox.square(
            dimension: side,
            child: BoardView(game: game, drag: drag),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: SuspectTray(game: game, drag: drag),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: CluePanel(game: game),
                ),
              ),
              _Tools(
                game: game,
                onCheck: _check,
                onNext: _nextCase == null ? null : () => _open(_nextCase!),
                onReview: _close,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The badge that follows the finger while someone is being dragged.
class _CarriedToken extends StatelessWidget {
  const _CarriedToken({required this.drag, required this.stage});
  final DragState drag;
  final GlobalKey stage;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: drag,
      builder: (context, _) {
        final person = drag.person;
        final box = stage.currentContext?.findRenderObject() as RenderBox?;
        if (person == null || box == null) return const SizedBox.shrink();
        final at = box.globalToLocal(drag.tokenCenter);
        final size = drag.tokenSize;
        return Positioned(
          left: at.dx - size / 2,
          top: at.dy - size / 2,
          child: IgnorePointer(
            child: PersonToken(
              drag.game.puzzle.people[person],
              size: size,
              lifted: true,
            ),
          ),
        );
      },
    );
  }
}

/// The tools under the statements, or the outcome once the case is closed.
class _Tools extends StatelessWidget {
  const _Tools({
    required this.game,
    required this.onCheck,
    required this.onNext,
    required this.onReview,
  });

  final GameController game;
  final VoidCallback onCheck;
  final VoidCallback? onNext;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: SizedBox(
          height: 52,
          child: game.solved ? _closed(context) : _open(),
        ),
      ),
    );
  }

  Widget _open() {
    return Row(
      children: [
        Expanded(
          child: _Tool(
            icon: Icons.undo_rounded,
            label: 'Annuler',
            onTap: game.canUndo ? game.undo : null,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _Tool(
            icon: Icons.close_rounded,
            label: 'Croix',
            active: game.markMode,
            onTap: game.toggleMarkMode,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _Tool(
            icon: Icons.lightbulb_outline_rounded,
            label: 'Indice',
            onTap: game.hint,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: onCheck,
            style: FilledButton.styleFrom(padding: EdgeInsets.zero),
            child: Text(game.allPlaced ? 'Conclure' : 'V\u00e9rifier'),
          ),
        ),
      ],
    );
  }

  Widget _closed(BuildContext context) {
    final murderer = game.puzzle.people[game.puzzle.murderer];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Material(
            color: Palette.surface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onReview,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    PersonToken(murderer, size: 30, ring: TokenRing.selected),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Class\u00e9e\u00a0: ${murderer.firstName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (onNext != null) ...[
          const SizedBox(width: 8),
          FilledButton(onPressed: onNext, child: const Text('Suivante')),
        ],
      ],
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final color = active
        ? Palette.brass
        : (enabled ? Palette.text : Palette.muted.withValues(alpha: 0.45));
    return Semantics(
      button: true,
      enabled: enabled,
      toggled: active ? true : null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: active ? Palette.brass.withValues(alpha: 0.16) : Palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: active ? Palette.brass : Colors.transparent,
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 21, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: Fonts.body,
                  fontSize: 11,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
