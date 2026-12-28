<p align="center">
  <img src="docs/vitrine.png" alt="Sans Alibi : l'accueil, une enquête en cours et une affaire classée" width="100%">
</p>

# Sans Alibi

**Une maison, une victime, un seul coupable.** Sans Alibi est un jeu d'enquête et de logique pour
Android et iPhone : on ne devine rien, on déduit tout. Trente affaires, de la mise en bouche en
5×5 au casse-tête en 8×8, puis autant d'inédites que vous voulez, inventées par le téléphone
lui-même. Le tout hors ligne, sans compte et sans publicité.

[![App](https://github.com/LePhilippeDucTai/murdoku/actions/workflows/app.yml/badge.svg)](https://github.com/LePhilippeDucTai/murdoku/actions/workflows/app.yml)
&nbsp;**[Télécharger la dernière version](https://github.com/LePhilippeDucTai/murdoku/releases/latest)**
&nbsp;·&nbsp;[Installer](#installer)&nbsp;·&nbsp;[Comment jouer](#comment-jouer)&nbsp;·&nbsp;[Sous le capot](#sous-le-capot)

## L'enquête

Victor Delacour est mort. Quatre personnes se trouvaient dans la maison : Agathe, Basile, Capucine
et Désiré. Personne n'a rien vu, mais chacun a laissé une trace, et le dossier tient en six
lignes :

> Agathe se trouve dans la colonne E. · Basile se trouve sur la ligne 2. · Victor Delacour est juste
> à côté d'un lit. · Capucine est dans la cuisine. · Désiré se trouve dans la colonne A. · Désiré
> est juste à côté d'une plante.

Trois règles suffisent à transformer ces six lignes en certitude :

1. **Une personne par ligne et par colonne.** Le plan de la maison est une grille ; la victime
   compte comme les autres.
2. **Les témoignages disent où.** Une pièce, un meuble voisin, un mur, un point cardinal : chaque
   phrase élimine des cases. À elles seules, elles ne laissent qu'une façon de placer tout le monde.
3. **Le coupable n'a pas d'alibi.** Quand tout le monde est placé, la victime partage sa pièce
   avec une seule personne. C'est elle.

<details>
<summary><b>La première affaire, pas à pas</b> (elle y perd son mystère)</summary>

<br>

- **Désiré** est dans la colonne A et touche la plante (B5) : il est en A5.
- **Victor** touche le lit (E3) : il est en E2, en D3 ou en E4. Mais la colonne E est celle
  d'Agathe. Il est donc en D3.
- **Capucine** est dans la cuisine, qui n'occupe que les lignes 4 et 5. Désiré tient la ligne 5 :
  elle est sur la ligne 4. Les colonnes A, D et E sont prises, et B4 est dans la véranda : il ne
  reste que C4.
- Restent les lignes 1 et 2. **Basile** est sur la ligne 2, dans la seule colonne libre : B2.
  **Agathe** a donc la ligne 1, colonne E : E1.
- Victor est dans la cave. Qui d'autre s'y trouve ? **Agathe**, et elle seule.

</details>

### Pourquoi on ne devine jamais

Placer $N$ personnes à raison d'une par ligne et par colonne, c'est choisir une permutation : il y
a au plus $N!$ plans possibles, soit 120 en 5×5, 40 320 en 8×8 et 3 628 800 en 10×10. Chaque
témoignage est un filtre sur cet ensemble, et une affaire n'est publiée que si les filtres n'en
laissent passer qu'un :

$$\bigl|\{\sigma \in \mathfrak{S}_N \;:\; \sigma \text{ respecte tous les témoignages}\}\bigr| = 1$$

La règle du coupable n'entre pas en compte : les témoignages suffisent, et elle ne sert qu'à nommer
l'assassin. Aucun témoignage n'est là pour faire nombre non plus : retirez-en un seul, n'importe
lequel, et l'affaire admet plusieurs solutions, même pour qui s'aide de cette règle. Le générateur garantit ces deux propriétés à la construction, et un
second programme, écrit indépendamment, les revérifie par force brute sur les trente affaires.

Le niveau dit quel raisonnement il faut :

- **Facile** : chaque déduction découle de la précédente.
- **Moyen** : cela ne suffit plus. Il faut aussi raisonner sur deux personnes à la fois : si elles
  se partagent deux lignes, ces lignes sont fermées aux autres.
- **Difficile** : par moments, il faut supposer quelqu'un sur une case et constater que cela ne
  tient pas. Une à trois suppositions bien choisies suffisent, jamais l'une dans l'autre.

### Des affaires à volonté

À l'accueil, sous « Affaires inédites », touchez un niveau : le téléphone invente une maison, un
mobilier, un meurtre et juste assez de témoignages pour le résoudre. Ces affaires obéissent aux
mêmes exigences que les trente autres : une seule solution, aucun témoignage en trop, et le
raisonnement de leur niveau. Un quatrième niveau leur est réservé : **Expert**, avec des maisons
en 9×9 et 10×10 et jusqu'à dix personnes à placer. Une fois l'une classée, **Nouvelle affaire** enchaîne sur la
suivante.

L'accueil garde les affaires en cours et les dernières classées. Une affaire inédite que vous
n'avez pas commencée cède sa place à la suivante.

## Le jeu en images

<table>
  <tr>
    <td align="center"><img src="docs/captures/accueil.png" width="200" alt="L'accueil et ses trente plans"><br><sub>Des affaires inédites à volonté, et trente plans à colorer en enquêtant</sub></td>
    <td align="center"><img src="docs/captures/enquete.png" width="200" alt="Une enquête en cours"><br><sub>Le plan, les suspects, les témoignages</sub></td>
    <td align="center"><img src="docs/captures/temoignage.png" width="200" alt="Un témoignage situé sur le plan"><br><sub>Un témoignage touché s'éclaire sur le plan</sub></td>
    <td align="center"><img src="docs/captures/liste.png" width="200" alt="La liste des témoignages agrandie, le plan visible derrière"><br><sub>La liste se tire vers le haut, le plan reste visible derrière</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/captures/notes.png" width="200" alt="Plusieurs suspects notés sur une même case"><br><sub>Les suspects possibles se notent case par case</sub></td>
    <td align="center"><img src="docs/captures/accusation.png" width="200" alt="Le moment d'accuser"><br><sub>Tout le monde est placé : qui a tué ?</sub></td>
    <td align="center"><img src="docs/captures/verdict.png" width="200" alt="Le coupable démasqué, sa pièce éclairée sur le plan"><br><sub>Le verdict, avec la pièce du crime sous les yeux</sub></td>
    <td align="center"><img src="docs/captures/nuit.png" width="200" alt="Une enquête en thème sombre"><br><sub>Le jeu suit le thème sombre du téléphone</sub></td>
  </tr>
</table>

<p align="center">
  <img src="docs/captures/tablette.png" width="720" alt="La mise en page tablette, plan à gauche et témoignages à droite"><br>
  <sub>Sur tablette, le plan et le dossier se partagent l'écran</sub>
</p>

## Installer

Tout se télécharge depuis la page
**[Releases](https://github.com/LePhilippeDucTai/murdoku/releases/latest)**. Chaque version y
dépose deux fichiers, compilés automatiquement à partir de ce dépôt :

| Fichier | Pour | Prêt à installer ? |
| --- | --- | --- |
| `sans-alibi-x.y.z-android.apk` | Téléphones et tablettes Android 7.0 ou plus | Oui |
| `sans-alibi-x.y.z-ios-unsigned.ipa` | iPhone et iPad, iOS 15 ou plus | Non : il faut d'abord le signer |

### Sur Android

1. Depuis le téléphone, ouvrez la page Releases et téléchargez le fichier `…-android.apk`.
2. Ouvrez-le. Android demande d'autoriser votre navigateur à installer des applications :
   acceptez, pour cette source seulement.
3. Touchez **Installer**. Si Play Protect signale une application qu'il ne connaît pas, c'est
   attendu, le jeu ne venant pas du Play Store : choisissez d'installer quand même.

Pour **mettre à jour**, installez simplement le fichier d'une version plus récente : la
progression est conservée. Si Android répond « Application non installée », la signature a changé
entre les deux versions ; il faut alors désinstaller l'ancienne, ce qui efface la progression.

### Sur iPhone et iPad

Apple n'accepte que les applications signées, et le fichier `.ipa` publié ici ne l'est pas : la
compilation est gratuite, la signature dépend de votre identifiant Apple. Avec un identifiant
gratuit, voici la marche à suivre, depuis un ordinateur Windows ou macOS :

1. Téléchargez le fichier `…-ios-unsigned.ipa` sur l'ordinateur.
2. Installez un outil de signature qui accepte un identifiant Apple gratuit, par exemple
   [Sideloadly](https://sideloadly.io) ou [AltStore](https://altstore.io).
3. Branchez l'iPhone, donnez le fichier `.ipa` à l'outil et connectez-vous avec votre identifiant
   Apple : il signe l'application pour votre appareil et l'installe.
4. Sur l'iPhone, activez le mode développeur s'il est demandé (Réglages → Confidentialité et
   sécurité), puis faites confiance à votre identifiant dans Réglages → Général → VPN et gestion
   de l'appareil.

Ce qu'il faut savoir avant de se lancer :

- Avec un identifiant gratuit, la signature **expire au bout de 7 jours** : il faut repasser par
  l'outil pour la renouveler. Apple limite aussi ce mode à trois applications par appareil.
- Une signature durable (un an, TestFlight, App Store) demande l'adhésion payante à l'Apple
  Developer Program. C'est la seule partie du projet qui ne peut pas être gratuite.
- Ces outils sont des logiciels tiers, indépendants de ce projet. La version iOS est compilée
  par l'intégration continue ; elle a été installée et lancée sur un iPhone.

Avec un Mac et Xcode, on peut aussi se passer de l'`.ipa` : voir ci-dessous.

### Depuis les sources

Avec [Flutter](https://docs.flutter.dev/get-started/install) 3.50 ou plus et un téléphone branché :

```sh
git clone https://github.com/LePhilippeDucTai/murdoku.git
cd murdoku/app
flutter run --release
```

Le détail (tests, compilation Android et iOS, organisation du code) est dans
[app/README.md](app/README.md).

## Comment jouer

| Pour… | Faites… |
| --- | --- |
| Placer quelqu'un | Touchez la personne puis une case, ou faites-la glisser sur le plan |
| La retirer | Faites-la glisser hors du plan, ou touchez-la deux fois |
| Exclure une case | Appui long sur la case : une croix apparaît |
| Exclure plusieurs cases | Outil **Croix**, puis glissez le doigt sur le plan |
| Noter plusieurs suspects sur une case | Outil **Notes** : touchez la case, puis chaque personne qui a pu s'y tenir |
| Noter les cases possibles d'une personne | Outil **Notes** : touchez la personne, puis les cases, ou glissez le doigt dessus |
| Lire un témoignage sur le plan | Touchez-le : les cases qu'il autorise s'éclairent |
| Lire la liste en grand, sur téléphone | Tirez son en-tête vers le haut : le plan reste visible derrière |
| Classer un témoignage exploité | Cochez-le : il est barré |
| Revenir en arrière | **Annuler**, coup par coup |
| Vous débloquer | **Vérifier** compte les erreurs, **Indice** place une personne |

Le jeu pâlit les lignes et les colonnes déjà occupées, relie d'un trait rouge deux personnes qui
se gênent, et retient tout après chaque coup : positions, croix, notes, témoignages barrés et
chronomètre. On peut fermer l'application au milieu d'une enquête et la retrouver telle quelle.

**Le mobilier compte.** « Juste à côté » d'un meuble veut dire sur une case qui le touche par un
côté. On ne peut pas se tenir sur une table, une plante, une étagère ou un piano ; on peut
s'asseoir sur une chaise, s'allonger sur un lit, se tenir sur un tapis.

## Sous le capot

- **`app/`** : l'application, écrite en [Flutter](https://flutter.dev). Le plan et son mobilier
  sont dessinés à la main dans un `CustomPainter`, les règles vivent à part de l'interface, et
  143 tests rejouent entre autres des enquêtes entières, de l'accueil à l'affaire suivante.
- **`app/lib/generator/`** : l'inventeur d'affaires de l'application. `deduction.dart` raisonne comme
  un joueur et `generator.dart` s'en sert pour choisir les témoignages.
  `dart run tool/invent.dart 300`, depuis `app/`, en imprime un lot à faire vérifier.
- **`gen.mjs`** : le générateur des trente affaires livrées avec le jeu. Il tire un plan, un mobilier et une solution, rédige
  les témoignages qui la décrivent, puis retire tous ceux dont on peut se passer sans que la
  solution cesse d'être unique. `node gen.mjs --app app/assets/puzzles.json` réécrit les trente
  affaires de l'application ; avec `--reclue` au lieu de `--app`, il garde les plans et les
  solutions et ne refait que les témoignages des affaires mal posées.
- **`logic.mjs`** : le raisonnement d'un joueur, dont le générateur se sert pour mesurer la
  difficulté d'une affaire.
- **`verify.py`** : le contre-expert. Il ne partage aucune ligne avec le générateur et reprend
  chaque affaire par force brute : une seule solution d'après les témoignages, un seul coupable, aucun témoignage en trop.
- **`.github/workflows/app.yml`** : l'intégration continue. À chaque modification, elle analyse
  et teste l'application, puis la compile pour Android et pour iOS sur les machines de GitHub,
  gratuites pour un dépôt public.
- **`index.html`, `app.js`, `style.css`, `puzzles.js`** : la toute première version du jeu, une
  simple page web avec dix énigmes. Pour y jouer, lancez `python3 -m http.server` à la racine du
  dépôt et ouvrez l'adresse affichée.

### Publier une version

Une version est un simple tag. Poussez-le, et l'intégration continue compile les deux fichiers
puis les attache à une nouvelle release :

```sh
git tag v1.1.0
git push origin v1.1.0
```

On peut aussi créer le tag depuis la page Releases de GitHub (« Draft a new release ») : les
fichiers viennent s'ajouter à la release quelques minutes plus tard.

Le même tag peut aussi envoyer une version iOS signée sur TestFlight, une fois les secrets
App Store Connect ajoutés au dépôt : voir
[app/README.md](app/README.md#sending-the-ios-releases-to-testflight).

Pour que les mises à jour Android s'installent par-dessus la version précédente, toutes les
versions doivent être signées avec la même clé. La marche à suivre, à faire une fois, est décrite
dans [app/README.md](app/README.md#signing-the-android-releases).

### Tenir cette page à jour

Les images de cette page ne sont pas des montages : elles sont tirées de l'application par
`app/tool/update_showcase.sh`, qui la photographie écran par écran. Quand l'interface change, on
relance le script et on relit le texte. Les sessions Claude Code le font avec le skill
`vitrine-readme` du dépôt.

## Crédits

La police [Libre Franklin](https://github.com/googlefonts/Libre-Franklin) est distribuée sous
licence SIL Open Font License ; son texte est dans `app/assets/fonts/`.
