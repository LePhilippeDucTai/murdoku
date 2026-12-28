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

class _Rules extends StatelessWidget {
  const _Rules(this.scroll);
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget rule(int number, String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Palette.brass,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: t.titleSmall!.copyWith(
                color: Palette.onBrass,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleMedium),
                const SizedBox(height: 3),
                Text(body, style: t.bodyMedium!.copyWith(color: Palette.muted)),
              ],
            ),
          ),
        ],
      ),
    );
    Widget legend(List<Furniture> items) => Wrap(
      spacing: 14,
      runSpacing: 10,
      children: [
        for (final f in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FurnitureIcon(f, size: 38),
              const SizedBox(width: 8),
              Text(f.label, style: t.bodyMedium),
            ],
          ),
      ],
    );
    return ListView(
      controller: scroll,
      padding: EdgeInsets.fromLTRB(
        22,
        4,
        22,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text('Comment jouer', style: t.headlineSmall),
        const SizedBox(height: 6),
        Text(
          'Une victime, des suspects, un plan de la maison. Retrouvez o\u00f9 se tenait chacun, et vous saurez qui a tu\u00e9.',
          style: t.bodyMedium!.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: 22),
        rule(
          1,
          'Une personne par ligne et par colonne',
          'Le plan est une grille. Chaque ligne et chaque colonne contient exactement une personne, victime comprise.',
        ),
        rule(
          2,
          'Les t\u00e9moignages disent o\u00f9',
          'Touchez un t\u00e9moignage pour voir sur le plan les cases qu\u2019il autorise. Barrez-le une fois exploit\u00e9.',
        ),
        rule(
          3,
          'Le coupable n\u2019a pas d\u2019alibi',
          'La victime partageait sa pi\u00e8ce avec une seule autre personne\u00a0: c\u2019est elle qui a tu\u00e9.',
        ),
        Text('Le mobilier', style: t.titleMedium),
        const SizedBox(height: 4),
        Text(
          '\u00ab\u00a0Juste \u00e0 c\u00f4t\u00e9\u00a0\u00bb d\u2019un meuble veut dire sur une case qui le touche par un c\u00f4t\u00e9. Le nord est en haut.',
          style: t.bodyMedium!.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: 14),
        Text(
          'On ne peut pas s\u2019y tenir',
          style: t.labelMedium!.copyWith(color: Palette.bad),
        ),
        const SizedBox(height: 8),
        legend(Furniture.values.where((f) => f.blocking).toList()),
        const SizedBox(height: 16),
        Text(
          'On peut s\u2019y tenir',
          style: t.labelMedium!.copyWith(color: Palette.good),
        ),
        const SizedBox(height: 8),
        legend(Furniture.values.where((f) => !f.blocking).toList()),
        const SizedBox(height: 24),
        Text('Les gestes', style: t.titleMedium),
        const SizedBox(height: 8),
        for (final (icon, text) in const [
          (
            Icons.touch_app_outlined,
            'Touchez une personne puis une case, ou faites-la glisser sur le plan.',
          ),
          (
            Icons.close_rounded,
            'Appui long sur une case vide pour y mettre une croix. Le mode Croix permet d\u2019en tracer plusieurs d\u2019un geste.',
          ),
          (
            Icons.undo_rounded,
            'Appui long sur une personne plac\u00e9e, ou glissez-la hors du plan, pour la retirer.',
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: Palette.brass),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: t.bodyMedium!.copyWith(color: Palette.muted),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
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

  @override
  Widget build(BuildContext context) {
    final puzzle = widget.game.puzzle;
    final victim = puzzle.people[puzzle.victim];
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tout le monde est \u00e0 sa place',
            style: t.labelMedium!.copyWith(color: Palette.good),
          ),
          const SizedBox(height: 4),
          Text('Qui a tu\u00e9 ${victim.name}\u00a0?', style: t.headlineSmall),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var p = 0; p < puzzle.n; p++)
                if (p != puzzle.victim)
                  _SuspectChoice(
                    person: puzzle.people[p],
                    cleared: _cleared.contains(p),
                    onTap: () {
                      if (widget.game.accuse(p)) {
                        Navigator.pop(context, true);
                        return;
                      }
                      final who = puzzle.people[p];
                      setState(() {
                        _cleared.add(p);
                        _answer =
                            '${who.firstName} n\u2019\u00e9tait pas dans la pi\u00e8ce de la victime. Regardez qui s\u2019y trouvait.';
                      });
                    },
                  ),
            ],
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
                      style: t.titleSmall!.copyWith(color: Palette.bad),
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
    return Opacity(
      opacity: cleared ? 0.4 : 1,
      child: Material(
        color: Palette.raised,
        shape: const StadiumBorder(side: BorderSide(color: Palette.outline)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: cleared ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 18, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PersonToken(person, size: 38),
                const SizedBox(width: 10),
                Text(
                  person.firstName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the solved-case dialog was closed with.
enum SolvedChoice { next, stay }

/// The closing scene of a case: the stamp, who did it, and how the investigation went.
Future<SolvedChoice?> showSolved(
  BuildContext context,
  GameController game, {
  required bool hasNext,
}) {
  game.store.slam();
  return showGeneralDialog<SolvedChoice>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fermer',
    barrierColor: Colors.black.withValues(alpha: 0.72),
    transitionDuration: const Duration(milliseconds: 520),
    transitionBuilder: (context, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: const Interval(0, 0.4),
      ),
      child: child,
    ),
    pageBuilder: (context, animation, _) =>
        _Solved(game: game, animation: animation, hasNext: hasNext),
  );
}

class _Solved extends StatelessWidget {
  const _Solved({
    required this.game,
    required this.animation,
    required this.hasNext,
  });
  final GameController game;
  final Animation<double> animation;
  final bool hasNext;

  @override
  Widget build(BuildContext context) {
    final puzzle = game.puzzle;
    final murderer = puzzle.people[puzzle.murderer];
    final victim = puzzle.people[puzzle.victim];
    final room = puzzle.rooms[puzzle.roomOf[puzzle.solution[puzzle.victim]]];
    final t = Theme.of(context).textTheme;
    final still = MediaQuery.disableAnimationsOf(context);
    final stamp = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.35, 1, curve: Curves.easeInCubic),
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Material(
            color: Palette.surface,
            borderRadius: BorderRadius.circular(26),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 96,
                    child: Center(
                      child: AnimatedBuilder(
                        animation: stamp,
                        builder: (context, child) {
                          final v = still ? 1.0 : stamp.value;
                          return Opacity(
                            opacity: v.clamp(0, 1),
                            child: Transform.rotate(
                              angle: -0.12,
                              child: Transform.scale(
                                scale: 2.4 - 1.4 * v,
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: const _Stamp(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PersonToken(murderer, size: 44, ring: TokenRing.selected),
                      const SizedBox(width: 14),
                      Flexible(
                        child: Text(murderer.firstName, style: t.headlineSmall),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${murderer.firstName} \u00e9tait ${murderer.feminine ? 'seule' : 'seul'} avec ${victim.name}\u00a0: ${_inRoom(room)}.',
                    textAlign: TextAlign.center,
                    style: t.bodyLarge!.copyWith(color: Palette.muted),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _Stat('Temps', formatDuration(game.progress.seconds)),
                      _Stat('Indices', '${game.progress.hints}'),
                      _Stat('V\u00e9rifications', '${game.progress.checks}'),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (hasNext)
                    FilledButton(
                      onPressed: () =>
                          Navigator.pop(context, SolvedChoice.next),
                      child: const Text('Affaire suivante'),
                    )
                  else
                    Text(
                      'Vous avez class\u00e9 toutes les affaires.',
                      textAlign: TextAlign.center,
                      style: t.titleSmall!.copyWith(color: Palette.brass),
                    ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.pop(context, SolvedChoice.stay),
                    child: const Text('Revoir le plan'),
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

class _Stamp extends StatelessWidget {
  const _Stamp();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(color: Palette.stamp, width: 3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: Palette.stamp, width: 1.5),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'AFFAIRE CLASS\u00c9E',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: Fonts.display,
            fontSize: 24,
            height: 1.1,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
            color: Palette.stamp,
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: t.titleLarge!.copyWith(
              fontFamily: Fonts.body,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: t.bodySmall),
        ],
      ),
    );
  }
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
      title: Text(title, style: Theme.of(context).textTheme.titleLarge),
      content: Text(
        body,
        style: Theme.of(context).textTheme.bodyMedium!
            .copyWith(color: Palette.muted),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: Palette.bad),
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
        final t = Theme.of(context).textTheme;
        Widget toggle(
          String title,
          String subtitle,
          bool value,
          ValueChanged<bool> onChanged,
        ) => SwitchListTile(
          value: value,
          onChanged: onChanged,
          contentPadding: const EdgeInsets.symmetric(horizontal: 22),
          title: Text(title, style: t.titleMedium),
          subtitle: Text(subtitle, style: t.bodySmall),
        );
        return Padding(
          padding: EdgeInsets.only(
            bottom: math.max(12, MediaQuery.paddingOf(context).bottom),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                child: Text('R\u00e9glages', style: t.headlineSmall),
              ),
              toggle(
                'Vibrations',
                'Un l\u00e9ger retour \u00e0 chaque geste.',
                store.haptics,
                (v) => store.haptics = v,
              ),
              toggle(
                'Griser les lignes occup\u00e9es',
                'Assombrit les cases d\u2019une ligne ou d\u2019une colonne d\u00e9j\u00e0 prise.',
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
                  contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                  leading: const Icon(
                    Icons.restart_alt_rounded,
                    color: Palette.bad,
                  ),
                  title: Text(
                    'Recommencer l\u2019affaire',
                    style: t.titleMedium!.copyWith(color: Palette.bad),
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
                  contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Palette.bad,
                  ),
                  title: Text(
                    'Effacer toute la progression',
                    style: t.titleMedium!.copyWith(color: Palette.bad),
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
