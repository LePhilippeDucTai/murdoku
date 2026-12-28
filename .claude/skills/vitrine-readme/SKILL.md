---
name: vitrine-readme
description: Met à jour la vitrine du dépôt (le README.md de la racine, docs/vitrine.png et docs/captures/) pour qu'elle montre et décrive l'application Sans Alibi telle qu'elle est. À utiliser dès qu'un changement touche ce que le joueur voit ou fait - écrans, couleurs, textes, gestes, outils, règles, mobilier, nombre d'affaires, fichiers publiés, procédure d'installation - donc après toute modification de app/lib/ui/, app/lib/game/, app/assets/ ou du workflow de release, et chaque fois qu'on demande de rafraîchir les captures, le README ou la page d'accueil du dépôt, même sans nommer ce skill.
---

# Tenir la vitrine à jour

Le README de la racine est la première chose que voit un visiteur du dépôt. Ses images sont
tirées de l'application elle-même, et son texte décrit des gestes et des écrans précis. Une
vitrine qui montre l'ancienne interface, ou qui explique un geste disparu, trompe le lecteur au
moment où il décide d'installer le jeu. Ce skill sert à garder les deux alignés.

## 1. Mesurer ce qui a changé

Partez du code, pas du README :

```sh
git diff --stat origin/main... -- app/lib app/assets app/test/screenshots_test.dart .github
```

Dressez la liste de ce qu'un joueur remarquerait : un écran ajouté ou réorganisé, un bouton
renommé, un geste modifié, une couleur ou une police changée, de nouvelles affaires, un fichier
de release renommé. Si rien de visible n'a bougé (refactorisation, tests, correctif interne),
dites-le et arrêtez-vous là : régénérer des images identiques ne ferait que du bruit dans
l'historique.

## 2. Refaire les images

```sh
app/tool/update_showcase.sh
```

Le script lance `app/test/screenshots_test.dart`, qui photographie les écrans de la vraie
application, puis `app/tool/make_showcase.js`, qui en tire `docs/vitrine.png` (la bannière) et
`docs/captures/*.png` (la galerie). Il lui faut Flutter, et Node avec Playwright.

- Ne retouchez jamais ces images à la main : elles doivent pouvoir être refaites à l'identique.
- Si le harnais échoue parce qu'il cherche un texte ou un bouton qui n'existe plus, c'est le
  signe que l'interface a changé : corrigez le scénario du harnais, ne le contournez pas.
- Un nouvel écran ou un nouvel état mérite sa place ? Ajoutez son scénario dans
  `screenshots_test.dart`, son entrée dans le tableau `gallery` de `make_showcase.js`, puis sa
  vignette et sa légende dans le README.
- Les trois écrans de la bannière sont listés dans `banner`, et ses trois pastilles (« 30
  affaires », etc.) sont écrites en dur dans `make_showcase.js` : mettez-les à jour si elles
  deviennent fausses.

Ouvrez ensuite chaque image régénérée et regardez-la vraiment : écran vide, texte coupé,
téléphone qui sort de la bannière, capture qui ne montre plus ce que dit sa légende. Le script
réussit aussi quand l'image est laide.

## 3. Relire le texte contre le code

Chaque section du README a une source de vérité. Relisez celles que le changement touche, et
corrigez le texte plutôt que de le laisser « à peu près juste ».

| Section du README | Ce qui fait foi |
| --- | --- |
| Accroche, nombre et taille des affaires | `app/assets/puzzles.json` |
| « L'enquête » et sa résolution pas à pas | La première affaire de `puzzles.json` |
| « Le jeu en images », légendes | Les images de `docs/captures/` |
| « Installer » : noms de fichiers | `.github/workflows/app.yml` |
| « Installer » : versions minimales | `minSdk` de l'APK, `IPHONEOS_DEPLOYMENT_TARGET` du projet iOS |
| « Comment jouer », mobilier | `showRules` dans `app/lib/ui/sheets.dart`, `app/lib/game/game_controller.dart`, `Furniture` dans `app/lib/model/puzzle.dart` |
| « Sous le capot » : nombre de tests | La dernière ligne de `flutter test` |
| « Publier une version » | Le job `release` de `app.yml` |

Deux vérifications qui évitent les erreurs les plus fréquentes :

```sh
# Combien d'affaires, de quelles tailles ?
python3 -c "import json,collections as c; d=json.load(open('app/assets/puzzles.json')); print(len(d), sorted(c.Counter(p['N'] for p in d).items()))"
# Toutes les images citées existent-elles ?
grep -o 'docs/[a-z/._-]*\.png' README.md | sort -u | xargs ls -l
```

Si les affaires ont été régénérées, la première n'est plus la même : réécrivez la liste des
témoignages et la résolution pas à pas, en refaisant chaque déduction à la main sur le nouveau
plan. Un raisonnement faux dans la vitrine d'un jeu de logique se voit tout de suite.

## 4. Garder le ton

Le README est écrit en français, pour quelqu'un qui découvre le jeu : phrases courtes,
vouvoiement dans les marches à suivre, une idée par paragraphe. Conservez l'ordre des sections
(l'enquête, les images, installer, jouer, sous le capot) : il suit les questions d'un visiteur.

N'affirmez que ce qui a été vérifié. La phrase qui dit que la version iOS n'a pas encore été
essayée sur un appareil, par exemple, reste tant que personne ne l'a fait ; une plateforme, une
langue ou une fonction n'entre dans la vitrine que lorsqu'elle existe dans le code.

## 5. Livrer

- Mettez les images régénérées et le texte corrigé dans le même commit : l'un sans l'autre
  laisse la vitrine incohérente.
- `app/README.md` est la notice des développeurs, en anglais. Mettez-le à jour aussi si la
  compilation, l'intégration continue ou l'organisation du code ont changé.
- Dites à la personne ce qui a changé dans la vitrine et montrez-lui la nouvelle bannière, ou
  dites qu'aucune mise à jour n'était nécessaire et pourquoi.
