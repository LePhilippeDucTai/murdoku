<p align="center">
  <img src="docs/vitrine.png" alt="Sans Alibi : l'accueil, une enquête en cours et une affaire classée" width="100%">
</p>

# Sans Alibi

**Une maison, une victime, un seul coupable.** Sans Alibi est un jeu d'enquête et de logique pour
Android et iPhone : on ne devine rien, on déduit tout. Trente affaires, de la mise en bouche en
5×5 au casse-tête en 8×8, à résoudre hors ligne, sans compte et sans publicité.

[![App](https://github.com/LePhilippeDucTai/murdoku/actions/workflows/app.yml/badge.svg)](https://github.com/LePhilippeDucTai/murdoku/actions/workflows/app.yml)
&nbsp;**[Télécharger la dernière version](https://github.com/LePhilippeDucTai/murdoku/releases/latest)**
&nbsp;·&nbsp;[Installer](#installer)&nbsp;·&nbsp;[Comment jouer](#comment-jouer)&nbsp;·&nbsp;[Sous le capot](#sous-le-capot)

## L'enquête

Victor Delacour est mort. Quatre personnes se trouvaient dans la maison : Agathe, Basile, Capucine
et Désiré. Personne n'a rien vu, mais chacun a laissé une trace, et le dossier tient en sept
lignes :

> Agathe est dans la cave. · Basile est dans la véranda. · Victor Delacour est juste à côté d'un
> lit. · Capucine est dans la cuisine. · Capucine n'est sur aucun meuble. · Capucine se trouve sur
> la ligne 4. · Désiré se trouve sur la ligne 5.

Trois règles suffisent à transformer ces sept lignes en certitude :

1. **Une personne par ligne et par colonne.** Le plan de la maison est une grille ; la victime
   compte comme les autres.
2. **Les témoignages disent où.** Une pièce, un meuble voisin, un mur, un point cardinal : chaque
   phrase élimine des cases.
3. **Le coupable n'a pas d'alibi.** Quand tout le monde est placé, la victime partage sa pièce
   avec une seule personne. C'est elle.

<details>
<summary><b>La première affaire, pas à pas</b> (elle y perd son mystère)</summary>

<br>

- **Capucine** est dans la cuisine, sur la ligne 4, et sur aucun meuble : il ne lui reste que
  C4 ou D4. Avec **Désiré** sur la ligne 5, les lignes 4 et 5 sont prises.
- Agathe, Basile et Victor se partagent donc les lignes 1 à 3. **Victor** touche le lit (E3) : il
  est en E2 ou en D3. **Basile**, dans la véranda, est en B2 ou en C3. Ces deux-là occupent les
  lignes 2 et 3, ce qui envoie **Agathe** sur la ligne 1 de la cave : C1, D1 ou E1.
- Supposons Victor en E2. Basile prend alors la ligne 3, donc C3, et Capucine doit quitter la
  colonne C pour D4. Les colonnes C, D et E sont prises : Agathe n'a plus de case. Contradiction.
- Donc **Victor est en D3** et **Basile en B2**. Capucine glisse en C4, Agathe n'a plus que E1,
  et Désiré hérite de la seule colonne libre : A5.
- Victor est dans la cave. Qui d'autre s'y trouve ? **Agathe**, et elle seule.

</details>

### Pourquoi on ne devine jamais

Placer $N$ personnes à raison d'une par ligne et par colonne, c'est choisir une permutation : il y
a au plus $N!$ plans possibles, soit 120 en 5×5 et 40 320 en 8×8. Chaque témoignage est un filtre
sur cet ensemble, et une affaire n'est publiée que si les filtres n'en laissent passer qu'un :

$$\bigl|\{\sigma \in \mathfrak{S}_N \;:\; \sigma \text{ respecte tous les témoignages}\}\bigr| = 1$$

Le générateur le garantit à la construction, et un second programme, écrit indépendamment, le
revérifie par force brute sur les trente affaires. Il y a donc toujours un chemin logique
jusqu'au coupable.

## Le jeu en images

<table>
  <tr>
    <td align="center"><img src="docs/captures/accueil.png" width="200" alt="L'accueil et ses trente plans"><br><sub>Trente plans, qui prennent leurs couleurs à mesure qu'on enquête</sub></td>
    <td align="center"><img src="docs/captures/enquete.png" width="200" alt="Une enquête en cours"><br><sub>Le plan, les suspects, les témoignages</sub></td>
    <td align="center"><img src="docs/captures/temoignage.png" width="200" alt="Un témoignage situé sur le plan"><br><sub>Un témoignage touché s'éclaire sur le plan</sub></td>
    <td align="center"><img src="docs/captures/liste.png" width="200" alt="La liste des témoignages agrandie, le plan visible derrière"><br><sub>La liste se tire vers le haut, le plan reste visible derrière</sub></td>
  </tr>
  <tr>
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
| Lire un témoignage sur le plan | Touchez-le : les cases qu'il autorise s'éclairent |
| Lire la liste en grand, sur téléphone | Tirez son en-tête vers le haut : le plan reste visible derrière |
| Classer un témoignage exploité | Cochez-le : il est barré |
| Revenir en arrière | **Annuler**, coup par coup |
| Vous débloquer | **Vérifier** compte les erreurs, **Indice** place une personne |

Le jeu pâlit les lignes et les colonnes déjà occupées, relie d'un trait rouge deux personnes qui
se gênent, et retient tout après chaque coup : positions, croix, témoignages barrés et
chronomètre. On peut fermer l'application au milieu d'une enquête et la retrouver telle quelle.

**Le mobilier compte.** « Juste à côté » d'un meuble veut dire sur une case qui le touche par un
côté. On ne peut pas se tenir sur une table, une plante, une étagère ou un piano ; on peut
s'asseoir sur une chaise, s'allonger sur un lit, se tenir sur un tapis.

## Sous le capot

- **`app/`** : l'application, écrite en [Flutter](https://flutter.dev). Le plan et son mobilier
  sont dessinés à la main dans un `CustomPainter`, les règles vivent à part de l'interface, et
  89 tests rejouent entre autres des enquêtes entières, de l'accueil à l'affaire suivante.
- **`gen.mjs`** : le générateur d'affaires. Il tire un plan, un mobilier et une solution, rédige
  les témoignages qui la décrivent, puis retire tous ceux dont on peut se passer sans que la
  solution cesse d'être unique. `node gen.mjs --app
  app/assets/puzzles.json` réécrit les trente affaires de l'application.
- **`verify.py`** : le contre-expert. Il ne partage aucune ligne avec le générateur et reprend
  chaque affaire par force brute : une seule solution, un seul coupable.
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
