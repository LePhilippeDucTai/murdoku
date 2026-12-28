import '../model/puzzle.dart';

/// The sentence of a clue. [value] is the room, row or column it names, and [q] the second
/// person of a clue between two people.
String wordClue(
  Puzzle z,
  ClueType type,
  int p, {
  int? q,
  int? value,
  Furniture? furniture,
}) {
  final person = z.people[p];
  final x = person.name;
  final e = person.feminine ? 'e' : '';
  final y = q == null ? '' : z.people[q].name;
  final thanY = RegExp('^[AEIOU\u00c9H]').hasMatch(y) ? "qu'$y" : 'que $y';
  return switch (type) {
    ClueType.room => '$x est dans ${roomWithArticle(z.rooms[value!])}.',
    ClueType.notRoom =>
      "$x n'est pas dans ${roomWithArticle(z.rooms[value!])}.",
    ClueType.row => '$x se trouve sur la ligne ${value! + 1}.',
    ClueType.col =>
      '$x se trouve dans la colonne ${String.fromCharCode(0x41 + value!)}.',
    ClueType.on => switch (furniture!) {
      Furniture.chair => '$x est assis$e sur une chaise.',
      Furniture.bed => '$x est allong\u00e9$e sur un lit.',
      Furniture.rug => '$x est debout sur un tapis.',
      _ => throw ArgumentError.value(furniture, 'furniture', 'is blocking'),
    },
    ClueType.free => "$x n'est sur aucun meuble.",
    ClueType.next =>
      "$x est juste \u00e0 c\u00f4t\u00e9 d'${furniture!.withArticle}.",
    ClueType.edge => '$x est contre un mur ext\u00e9rieur de la maison.',
    ClueType.inner => '$x ne touche aucun mur ext\u00e9rieur.',
    ClueType.alone => '$x est seul$e dans sa pi\u00e8ce.',
    ClueType.same => '$x et $y sont dans la m\u00eame pi\u00e8ce.',
    ClueType.diff => '$x et $y ne sont pas dans la m\u00eame pi\u00e8ce.',
    ClueType.north => '$x est plus au nord (plus haut) $thanY.',
    ClueType.west => "$x est plus \u00e0 l'ouest (plus \u00e0 gauche) $thanY.",
    ClueType.nextTo =>
      '$x et $y se touchent en diagonale (cases voisines par un coin).',
  };
}
