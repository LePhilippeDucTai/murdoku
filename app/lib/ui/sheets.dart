import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../game/game_controller.dart';
import '../model/progress.dart';
import '../model/puzzle.dart';
import 'person_token.dart';
import 'plan_painter.dart';
import 'theme.dart';

/// The rules of the game, with the furniture legend.
Future<void> showRules(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      maxChildSize: 0.96,
      minChildSize: 0.5,
      builder: (context, scroll) => _Rules(scroll),
    ),
  );
}

/// Three rooms and three people, to show each rule instead of only stating it.
final _example = Puzzle(
  id: 0,
  level: Level.easy,
  n: 3,
  rooms: const ['Salon', 'Cave', 'Bureau'],
  roomOf: const [0, 0, 1, 0, 2, 1, 2, 2, 1],
  furniture: List.filled(9, null),
  people: const [
    Person(name: 'Agathe', feminine: true, isVictim: false),
    Person(name: 'Basile', feminine: false, isVictim: false),
    Person(name: 'Victor', feminine: false, isVictim: true),
  ],
  victim: 2,
  murderer: 0,
  solution: const [1, 8, 3],
  clues: const [],
);

class _Rules extends StatelessWidget {
  const _Rules(this.scroll);
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final quiet = t.bodyMedium!.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    Widget rule(MiniPlan picture, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 88, child: picture),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleMedium),
                const SizedBox(height: 4),
                Text(body, style: quiet),
              ],
            ),
          ),
        ],
      ),
    );
    Widget legend(String title, bool blocking) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final f in Furniture.values)
                if (f.blocking == blocking)
                  SizedBox(
                    width: 72,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FurnitureIcon(f, size: 48),
                        const SizedBox(height: 4),
                        Text(f.label, style: t.labelSmall),
                      ],
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
    return ListView(
      controller: scroll,
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text('Comment jouer', style: t.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Retrouvez où se tenait chacun, et vous saurez qui a\u00a0tué.',
          style: t.bodyLarge,
        ),
        const SizedBox(height: 24),
        rule(
          MiniPlan(_example, people: const {0: 4}, shaded: const {1, 3, 5, 7}),
          'Une personne par ligne et par colonne',
          'Victime comprise. Les cases d’une ligne ou d’une colonne déjà prise pâlissent.',
        ),
        rule(
          MiniPlan(_example, highlighted: const {2, 5, 8}, spotlight: true),
          'Les témoignages disent où',
          'Touchez-en un\u00a0: les cases qu’il autorise s’éclairent. Barrez-le une fois exploité.',
        ),
        rule(
          MiniPlan(
            _example,
            people: const {0: 1, 1: 8, 2: 3},
            highlighted: const {0, 1, 3},
          ),
          'Le coupable n’a pas d’alibi',
          'Une seule personne partageait la pièce de la victime\u00a0: c’est elle qui a tué.',
        ),
        const SizedBox(height: 4),
        Text('Le mobilier', style: t.titleLarge),
        const SizedBox(height: 4),
        Text(
          '«\u00a0Juste à côté\u00a0» d’un meuble veut dire sur une case qui le touche par un côté. Le nord est en haut.',
          style: quiet,
        ),
        legend('On ne peut pas s’y tenir', true),
        legend('On peut s’y tenir', false),
        const SizedBox(height: 28),
        Text('Les gestes', style: t.titleLarge),
        const SizedBox(height: 4),
        for (final (action, gesture) in const [
          (
            'Placer',
            'Touchez une personne puis une case, ou faites-la glisser sur le plan.',
          ),
          (
            'Retirer',
            'Appuyez longuement sur la personne, ou glissez-la hors du plan.',
          ),
          (
            'Exclure',
            'Appuyez longuement sur une case vide pour y mettre une croix. L’outil Croix en trace plusieurs d’un geste.',
          ),
          (
            'Noter',
            'Avec l’outil Notes, touchez une case puis tous ceux qui ont pu s’y tenir. Ou une personne, puis ses cases possibles.',
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 72,
                  child: Text(
                    action,
                    style: t.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(child: Text(gesture, style: quiet)),
              ],
            ),
          ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Compris'),
        ),
      ],
    );
  }
}

/// Asks who the murderer is. Returns true once the right person has been named.
Future<bool> showAccusation(BuildContext context, GameController game) async {
  final found = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // The plan holds the answer: it stays readable behind the question.
    barrierColor: Colors.black.withValues(alpha: 0.2),
    builder: (context) => _Accusation(game),
  );
  return found ?? false;
}

class _Accusation extends StatefulWidget {
  const _Accusation(this.game);
  final GameController game;

  @override
  State<_Accusation> createState() => _AccusationState();
}

class _AccusationState extends State<_Accusation> {
  final Set<int> _cleared = {};
  String? _answer;

  void _accuse(int person) {
    if (widget.game.accuse(person)) {
      Navigator.pop(context, true);
      return;
    }
    final name = widget.game.puzzle.people[person].firstName;
    setState(() {
      _cleared.add(person);
      _answer = '$name n’était pas dans la pièce de la victime.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final puzzle = widget.game.puzzle;
    final victim = puzzle.people[puzzle.victim];
    final t = context.text;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Qui a tué ${victim.name}\u00a0?', style: t.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Tout le monde est à sa place. Regardez qui partageait sa pièce.',
            style: t.bodyMedium!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var p = 0; p < puzzle.n; p++)
                  if (p != puzzle.victim)
                    SizedBox(
                      width: (box.maxWidth - 8) / 2,
                      child: _SuspectChoice(
                        person: puzzle.people[p],
                        cleared: _cleared.contains(p),
                        onTap: () => _accuse(p),
                      ),
                    ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: _answer == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      _answer!,
                      style: t.titleMedium!.copyWith(
                        color: context.colors.error,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SuspectChoice extends StatelessWidget {
  const _SuspectChoice({
    required this.person,
    required this.cleared,
    required this.onTap,
  });
  final Person person;
  final bool cleared;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: cleared ? null : onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        alignment: Alignment.centerLeft,
      ),
      child: Row(
        children: [
          PersonToken(
            person,
            size: 34,
            emptySlot: cleared ? context.colors.outline : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(person.firstName),
            ),
          ),
        ],
      ),
    );
  }
}

/// What the solved-case sheet was closed with.
enum SolvedChoice { next, stay }

/// The closing scene of a case: who did it, and how the investigation went. It opens under the
/// plan, where the room of the crime stays lit.
Future<SolvedChoice?> showSolved(
  BuildContext context,
  GameController game, {
  required bool hasNext,
}) {
  return showModalBottomSheet<SolvedChoice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black.withValues(alpha: 0.2),
    builder: (context) => _Solved(game: game, hasNext: hasNext),
  );
}

class _Solved extends StatelessWidget {
  const _Solved({required this.game, required this.hasNext});
  final GameController game;
  final bool hasNext;

  @override
  Widget build(BuildContext context) {
    final puzzle = game.puzzle;
    final murderer = puzzle.people[puzzle.murderer];
    final victim = puzzle.people[puzzle.victim];
    final room = puzzle.rooms[puzzle.roomOf[puzzle.solution[puzzle.victim]]];
    final t = context.text;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Verdict(
                onLanded: game.store.slam,
                child: PersonToken(murderer, size: 64),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'C’était ${murderer.firstName}',
                      style: t.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${murderer.feminine ? 'Seule' : 'Seul'} avec ${victim.name} ${_inRoom(room)}.',
                      style: t.bodyLarge,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _report(game.progress),
            style: t.bodyMedium!.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          if (!hasNext) ...[
            const SizedBox(height: 8),
            Text(
              'C’était la dernière\u00a0: toutes les affaires sont classées.',
              style: t.titleMedium,
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, SolvedChoice.stay),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Revoir le plan'),
                  ),
                ),
              ),
              if (hasNext) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, SolvedChoice.next),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Affaire suivante'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// How the investigation went, in one sentence.
String _report(CaseProgress progress) {
  final minutes = progress.seconds ~/ 60, seconds = progress.seconds % 60;
  final time = minutes == 0
      ? '$seconds s'
      : '$minutes min ${seconds.toString().padLeft(2, '0')}';
  // Concluding takes one check: only the others were help.
  final checks = progress.checks - 1;
  final help = [
    if (progress.hints > 0)
      progress.hints == 1 ? '1 indice' : '${progress.hints}\u00a0indices',
    if (checks > 0)
      checks == 1 ? '1 vérification' : '$checks\u00a0vérifications',
  ];
  return 'Affaire classée en $time, '
      '${help.isEmpty ? 'sans aucune aide' : 'avec ${help.join(' et ')}'}.';
}

/// Brings the murderer's counter down onto the table, like a piece slammed into place.
class _Verdict extends StatelessWidget {
  const _Verdict({required this.child, required this.onLanded});
  final Widget child;
  final VoidCallback onLanded;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: still ? 1 : 480),
      // Waits for the sheet to be up before falling.
      curve: const Interval(0.4, 1, curve: Curves.easeInCubic),
      onEnd: onLanded,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.scale(scale: still ? 1 : 2.4 - 1.4 * v, child: child),
      ),
      child: child,
    );
  }
}

/// "dans la cave", "dans le bureau": the room name with its article. No room of the game starts
/// with a vowel sound ("hall" takes "le").
String _inRoom(String room) {
  final lower = room.toLowerCase();
  const feminine = {
    'cuisine',
    'biblioth\u00e8que',
    'chambre',
    'salle de bain',
    'v\u00e9randa',
    'salle \u00e0 manger',
    'cave',
  };
  return feminine.contains(lower) ? 'dans la $lower' : 'dans le $lower';
}

/// A yes or no question before something that cannot be undone.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: context.text.titleLarge),
      content: Text(body, style: context.text.bodyLarge),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: context.colors.error),
          child: Text(action),
        ),
      ],
    ),
  );
  return yes ?? false;
}

/// The settings, and from a case the option to start it again.
Future<void> showOptions(
  BuildContext context,
  Store store, {
  VoidCallback? onRestart,
  bool offerFullReset = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheet) => ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final t = context.text;
        final error = context.colors.error;
        Widget toggle(
          String title,
          String subtitle,
          bool value,
          ValueChanged<bool> onChanged,
        ) => SwitchListTile(
          value: value,
          onChanged: onChanged,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          title: Text(title, style: t.titleMedium),
          subtitle: Text(subtitle, style: t.bodySmall),
        );
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: math.max(12, MediaQuery.paddingOf(context).bottom),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text('R\u00e9glages', style: t.headlineSmall),
              ),
              toggle(
                'Vibrations',
                'Un l\u00e9ger retour \u00e0 chaque geste.',
                store.haptics,
                (v) => store.haptics = v,
              ),
              toggle(
                'Estomper les lignes occup\u00e9es',
                'P\u00e2lit les cases d\u2019une ligne ou d\u2019une colonne d\u00e9j\u00e0 prise.',
                store.shading,
                (v) => store.shading = v,
              ),
              toggle(
                'Chronom\u00e8tre',
                'Affiche le temps pass\u00e9 sur l\u2019affaire.',
                store.showClock,
                (v) => store.showClock = v,
              ),
              if (onRestart != null || offerFullReset)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(),
                ),
              if (onRestart != null)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: Icon(Icons.restart_alt, color: error),
                  title: Text(
                    'Recommencer l\u2019affaire',
                    style: t.titleMedium!.copyWith(color: error),
                  ),
                  onTap: () async {
                    final yes = await confirm(
                      context,
                      title: 'Recommencer\u00a0?',
                      body: 'Le plan, les croix et le chronom\u00e8tre de cette affaire seront effac\u00e9s.',
                      action: 'Recommencer',
                    );
                    if (!yes) return;
                    onRestart();
                    if (sheet.mounted) Navigator.pop(sheet);
                  },
                ),
              if (offerFullReset)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: Icon(Icons.delete_outline, color: error),
                  title: Text(
                    'Effacer toute la progression',
                    style: t.titleMedium!.copyWith(color: error),
                  ),
                  onTap: () async {
                    final yes = await confirm(
                      context,
                      title: 'Tout effacer\u00a0?',
                      body: 'Toutes les affaires redeviendront neuves. Cette action est d\u00e9finitive.',
                      action: 'Tout effacer',
                    );
                    if (!yes) return;
                    store.resetEverything();
                    if (sheet.mounted) Navigator.pop(sheet);
                  },
                ),
            ],
          ),
        );
      },
    ),
  );
}
