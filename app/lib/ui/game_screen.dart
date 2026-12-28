import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../game/game_controller.dart';
import '../model/progress.dart';
import '../model/puzzle.dart';
import 'board_view.dart';
import 'busy_label.dart';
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

class _GameScreenState extends State<GameScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final GameController game = GameController(widget.store, widget.puzzle);
  late final DragState drag = DragState(game);
  final GlobalKey _stage = GlobalKey();
  Timer? _timer;

  /// How far the list of statements is pulled up over the plan, on a phone.
  late final AnimationController _list = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  bool _foreground = true;
  PlanTool? _lastTool;

  @override
  void initState() {
    super.initState();
    widget.store.lastCase = widget.puzzle;
    game.addListener(_clearPlanForTool);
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
    _list.dispose();
    drag.dispose();
    game.dispose();
    super.dispose();
  }

  void _moveList({required bool open}) {
    final target = open ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _list.value = target;
    } else {
      _list.animateTo(target, curve: Curves.easeOutCubic);
    }
  }

  /// Crosses and notes are drawn on the plan: picking one of those tools takes the list off it.
  void _clearPlanForTool() {
    if (game.tool == _lastTool) return;
    _lastTool = game.tool;
    if (_lastTool != null && _list.value > 0) _moveList(open: false);
  }

  /// An invented case is followed by another one, invented when the player asks for it.
  bool get _endless => widget.store.isInvented(widget.puzzle);
  bool _inventing = false;

  VoidCallback? get _onNext => _endless || _nextCase != null ? _goOn : null;

  Future<void> _goOn() async {
    if (_inventing) return;
    if (!_endless) {
      _open(_nextCase!);
      return;
    }
    setState(() => _inventing = true);
    try {
      final z = await widget.store.invent(widget.puzzle.level);
      if (mounted) _open(z);
    } finally {
      if (mounted) setState(() => _inventing = false);
    }
  }

  /// The case that follows among those of the app: the next unsolved one, wrapping around.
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
    // The question and the verdict are read against the plan.
    _moveList(open: false);
    final found = await showAccusation(context, game);
    if (found && mounted) await _close();
  }

  Future<void> _close() async {
    final choice = await showSolved(
      context,
      game,
      next: _endless
          ? 'Nouvelle affaire'
          : _nextCase != null
          ? 'Affaire suivante'
          : null,
    );
    if (choice == SolvedChoice.next && mounted) await _goOn();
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
    return Scaffold(
      appBar: AppBar(
        systemOverlayStyle: systemBars(context),
        // Leaves the case even when the list is up, unlike the system's back gesture.
        leading: BackButton(onPressed: () => Navigator.pop(context)),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(puzzle.caseTitle, style: context.text.titleLarge),
        ),
        actions: [
          ListenableBuilder(
            listenable: Listenable.merge([game.clock, widget.store]),
            builder: (context, _) => widget.store.showClock
                ? _Clock(game.clock.value)
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Comment jouer',
            onPressed: () => showRules(context),
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(
            tooltip: 'Réglages',
            onPressed: () =>
                showOptions(context, widget.store, onRestart: game.reset),
            icon: const Icon(Icons.settings_outlined),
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

  /// Phone, upright: everything stacked, the plan and the statements visible together. The
  /// statements can be pulled up to the full height, and the plan shows through them.
  Widget _tall(Size size) {
    const around = EdgeInsets.fromLTRB(8, 6, 8, 2);
    final tray =
        around.vertical +
        SuspectTray.heightFor(
          size.width - around.horizontal,
          game.puzzle.people.length,
        );
    final side = math.min(
      size.width - 14,
      // Leaves room for two statements at least, or a single one under a plan so large that its
      // cells get small: the list can still be pulled up.
      math.max(
        220.0,
        size.height - tray - _Tools.height - (game.puzzle.n > 8 ? 98 : 134),
      ),
    );
    final listTop = side + tray;
    final expansion = PanelExpansion(
      position: _list,
      onToggle: () => _moveList(open: _list.value < 0.5),
      onDrag: (dy) => _list.value -= dy / listTop,
      onRelease: (speed) =>
          _moveList(open: speed.abs() > 300 ? speed < 0 : _list.value > 0.5),
    );
    return AnimatedBuilder(
      animation: _list,
      builder: (context, panel) => PopScope(
        canPop: _list.value == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _moveList(open: false);
        },
        child: Stack(
          children: [
            Positioned(
              left: (size.width - side - 10) / 2,
              top: 0,
              child: SizedBox.square(
                dimension: side,
                child: BoardView(game: game, drag: drag),
              ),
            ),
            Positioned(
              left: around.left,
              right: around.right,
              top: side + around.top,
              height: tray - around.vertical,
              // Only the plan shows through the list: names behind text would be noise.
              child: Opacity(
                opacity: 1 - _list.value,
                child: SuspectTray(game: game, drag: drag),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: listTop * (1 - _list.value),
              bottom: _Tools.height,
              child: ColoredBox(
                color: context.colors.surface.withValues(
                  alpha: 1 - (1 - _veil) * _list.value,
                ),
                child: panel,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _Tools(
                game: game,
                onCheck: _check,
                onNext: _onNext,
                onReview: _close,
                inventing: _inventing,
              ),
            ),
          ],
        ),
      ),
      child: CluePanel(game: game, expansion: expansion),
    );
  }

  /// Opacity of the list over the plan: the statements stay well above the contrast that
  /// reading needs, even over a black wall, and the cells they light up still show.
  static const _veil = 0.78;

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
              Expanded(child: CluePanel(game: game)),
              _Tools(
                game: game,
                onCheck: _check,
                onNext: _onNext,
                onReview: _close,
                inventing: _inventing,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The time spent on the case. Each digit has the same width, so that nothing moves as it runs.
class _Clock extends StatelessWidget {
  const _Clock(this.seconds);
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final style = context.text.titleSmall!.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    final digit = MediaQuery.textScalerOf(context).scale(style.fontSize!) * 0.7;
    final time = formatDuration(seconds);
    return Semantics(
      label: time,
      excludeSemantics: true,
      child: Row(
        children: [
          const SizedBox(width: 12),
          for (final char in time.split(''))
            SizedBox(
              width: char == ':' ? digit * 0.45 : digit,
              child: Text(char, textAlign: TextAlign.center, style: style),
            ),
        ],
      ),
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
    required this.inventing,
  });

  final GameController game;
  final VoidCallback onCheck;
  final VoidCallback? onNext;
  final VoidCallback onReview;

  /// Whether the next case is being invented.
  final bool inventing;

  static const height = 65.0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.outlineVariant)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: game.solved ? _closed(context) : _open(),
        ),
      ),
    );
  }

  List<Widget> _open() {
    return [
      Expanded(
        child: _Tool(
          icon: Icons.undo,
          label: 'Annuler',
          onTap: game.canUndo ? game.undo : null,
        ),
      ),
      Expanded(
        child: _Tool(
          icon: Icons.close,
          label: 'Croix',
          active: game.crossing,
          onTap: () => game.toggleTool(PlanTool.cross),
        ),
      ),
      // With everyone on the plan there is nobody left to write a note about.
      if (!game.allPlaced)
        Expanded(
          child: _Tool(
            icon: Icons.edit_outlined,
            label: 'Notes',
            active: game.noting,
            onTap: () => game.toggleTool(PlanTool.note),
          ),
        ),
      Expanded(
        child: _Tool(
          icon: Icons.lightbulb_outline,
          label: 'Indice',
          onTap: game.hint,
        ),
      ),
      // Checking is a tool like the others until everyone is placed. Then it is the one thing
      // left to do, and it looks like it.
      if (!game.allPlaced)
        Expanded(
          child: _Tool(
            icon: Icons.fact_check_outlined,
            label: 'Vérifier',
            onTap: onCheck,
          ),
        )
      else ...[
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: onCheck,
            style: FilledButton.styleFrom(padding: EdgeInsets.zero),
            child: const Text('Conclure'),
          ),
        ),
      ],
    ];
  }

  List<Widget> _closed(BuildContext context) {
    final murderer = game.puzzle.people[game.puzzle.murderer];
    return [
      Expanded(
        child: InkWell(
          onTap: onReview,
          borderRadius: rounded,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                PersonToken(murderer, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Coupable\u00a0: ${murderer.firstName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      if (onNext != null)
        FilledButton(
          onPressed: inventing ? null : onNext,
          child: BusyLabel('Suivante', busy: inventing),
        ),
    ];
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
    final colors = context.colors;
    final color = active
        ? colors.onSecondary
        : colors.onSurface.withValues(alpha: enabled ? 1 : 0.38);
    return Semantics(
      button: true,
      enabled: enabled,
      toggled: active ? true : null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: active ? colors.secondary : Colors.transparent,
        borderRadius: rounded,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: context.text.labelMedium!.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
