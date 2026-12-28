import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../model/puzzle.dart';
import 'person_token.dart';
import 'theme.dart';

const _wood = Color(0xFFA9774A);
const _woodDark = Color(0xFF5E3F27);
const _woodLight = Color(0xFFD0A574);
const _linen = Color(0xFFFBF7EE);
const _leaf = Color(0xFF3F8552);
const _leafLight = Color(0xFF63A86F);
const _clay = Color(0xFFB8683F);
const _blanket = Color(0xFF7284AC);
const _blanketFold = Color(0xFF94A4C8);
const _ebony = Color(0xFF231E29);
const _carpet = Color(0xFFB5524B);
const _books = [
  Color(0xFFB44A3F),
  Color(0xFF3F6F9A),
  Color(0xFFD9A441),
  Color(0xFF4E8A5B),
  Color(0xFF7B4E93),
];

/// Draws one piece of furniture, seen from above, inside [cell].
void paintFurniture(Canvas canvas, Rect cell, Furniture furniture) {
  final u = cell.shortestSide;
  final o = Offset(cell.center.dx - u / 2, cell.center.dy - u / 2);
  Rect box(double l, double t, double r, double b) =>
      Rect.fromLTRB(o.dx + l * u, o.dy + t * u, o.dx + r * u, o.dy + b * u);
  Offset at(double x, double y) => Offset(o.dx + x * u, o.dy + y * u);
  RRect round(Rect r, double radius) =>
      RRect.fromRectAndRadius(r, Radius.circular(radius * u));
  Paint fill(Color c) => Paint()..color = c;
  Paint stroke(Color c, [double w = 0.035]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1, w * u)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final shadow = fill(Colors.black.withValues(alpha: 0.16));

  switch (furniture) {
    case Furniture.table:
      canvas.drawCircle(at(.5, .535), .35 * u, shadow);
      canvas.drawCircle(at(.5, .5), .35 * u, fill(_wood));
      canvas.drawCircle(at(.5, .5), .35 * u, stroke(_woodDark));
      canvas.drawCircle(
        at(.5, .5),
        .27 * u,
        stroke(_woodLight.withValues(alpha: 0.7), 0.02),
      );
      canvas.drawCircle(at(.5, .5), .15 * u, fill(_linen));
      canvas.drawCircle(
        at(.5, .5),
        .15 * u,
        stroke(_woodDark.withValues(alpha: 0.55), 0.02),
      );
      canvas.drawCircle(
        at(.5, .5),
        .085 * u,
        stroke(_woodDark.withValues(alpha: 0.25), 0.02),
      );
    case Furniture.plant:
      canvas.drawCircle(at(.5, .53), .26 * u, shadow);
      canvas.drawCircle(at(.5, .5), .21 * u, fill(_clay));
      canvas.drawCircle(at(.5, .5), .21 * u, stroke(_woodDark, 0.03));
      for (var i = 0; i < 6; i++) {
        canvas.save();
        canvas.translate(at(.5, .5).dx, at(.5, .5).dy);
        canvas.rotate(i * math.pi / 3 + 0.3);
        final leaf = Rect.fromCenter(
          center: Offset(0, -.2 * u),
          width: .2 * u,
          height: .36 * u,
        );
        canvas.drawOval(leaf, fill(i.isEven ? _leaf : _leafLight));
        canvas.drawLine(
          Offset(0, -.06 * u),
          Offset(0, -.33 * u),
          stroke(Colors.black.withValues(alpha: 0.18), 0.018),
        );
        canvas.restore();
      }
      canvas.drawCircle(at(.5, .5), .07 * u, fill(_leaf));
    case Furniture.shelf:
      canvas.drawRRect(round(box(.1, .19, .9, .87), .06), shadow);
      canvas.drawRRect(round(box(.1, .16, .9, .84), .06), fill(_woodDark));
      for (final (top, bottom, start) in [(.22, .475, 0), (.525, .78, 3)]) {
        canvas.drawRect(
          box(.16, top, .84, bottom),
          fill(const Color(0xFF3D2A1B)),
        );
        var x = .17;
        var k = start;
        for (final w in const [.085, .11, .075, .1, .09, .11, .08]) {
          if (x + w > .835) break;
          final lean = k % 4 == 3 ? .03 : 0.0;
          canvas.drawRect(
            box(x, top + .025 + lean, x + w - .012, bottom),
            fill(_books[k % _books.length]),
          );
          x += w;
          k++;
        }
      }
    case Furniture.piano:
      canvas.drawRRect(round(box(.09, .21, .91, .85), .09), shadow);
      canvas.drawRRect(round(box(.09, .18, .91, .82), .09), fill(_ebony));
      canvas.drawLine(
        at(.2, .31),
        at(.8, .31),
        stroke(Colors.white.withValues(alpha: 0.2), 0.025),
      );
      canvas.drawRRect(round(box(.16, .47, .84, .74), .025), fill(_linen));
      for (var i = 1; i < 7; i++) {
        final x = .16 + i * (.68 / 7);
        canvas.drawLine(
          at(x, .49),
          at(x, .73),
          stroke(_ebony.withValues(alpha: 0.35), 0.012),
        );
        if (i != 3) {
          canvas.drawRect(box(x - .03, .47, x + .03, .62), fill(_ebony));
        }
      }
    case Furniture.chair:
      canvas.drawRRect(round(box(.2, .27, .8, .89), .12), shadow);
      canvas.drawRRect(round(box(.2, .24, .8, .86), .12), fill(_wood));
      canvas.drawRRect(round(box(.2, .24, .8, .86), .12), stroke(_woodDark));
      canvas.drawRRect(round(box(.3, .36, .7, .76), .08), fill(_woodLight));
      // The backrest wraps around the top of the seat, as seen from above.
      final back = Path()
        ..moveTo(at(.17, .5).dx, at(.17, .5).dy)
        ..lineTo(at(.17, .26).dx, at(.17, .26).dy)
        ..quadraticBezierTo(
          at(.17, .13).dx,
          at(.17, .13).dy,
          at(.3, .13).dx,
          at(.3, .13).dy,
        )
        ..lineTo(at(.7, .13).dx, at(.7, .13).dy)
        ..quadraticBezierTo(
          at(.83, .13).dx,
          at(.83, .13).dy,
          at(.83, .26).dx,
          at(.83, .26).dy,
        )
        ..lineTo(at(.83, .5).dx, at(.83, .5).dy);
      canvas.drawPath(back, stroke(_woodDark, 0.1));
    case Furniture.bed:
      canvas.drawRRect(round(box(.13, .1, .87, .95), .09), shadow);
      canvas.drawRRect(round(box(.13, .07, .87, .92), .09), fill(_wood));
      canvas.drawRRect(round(box(.13, .07, .87, .92), .09), stroke(_woodDark));
      canvas.drawRRect(round(box(.19, .13, .81, .87), .05), fill(_linen));
      canvas.drawRRect(round(box(.28, .17, .72, .36), .06), fill(Colors.white));
      canvas.drawRRect(
        round(box(.28, .17, .72, .36), .06),
        stroke(_woodDark.withValues(alpha: 0.35), 0.02),
      );
      canvas.drawRRect(round(box(.19, .44, .81, .87), .05), fill(_blanket));
      canvas.drawRect(box(.19, .44, .81, .53), fill(_blanketFold));
    case Furniture.rug:
      canvas.drawRRect(
        round(box(.1, .15, .9, .85), .05),
        fill(_carpet.withValues(alpha: 0.62)),
      );
      canvas.drawRRect(
        round(box(.17, .22, .83, .78), .03),
        stroke(_linen.withValues(alpha: 0.75), 0.022),
      );
      final diamond = Path()
        ..moveTo(at(.5, .32).dx, at(.5, .32).dy)
        ..lineTo(at(.7, .5).dx, at(.7, .5).dy)
        ..lineTo(at(.5, .68).dx, at(.5, .68).dy)
        ..lineTo(at(.3, .5).dx, at(.3, .5).dy)
        ..close();
      canvas.drawPath(diamond, stroke(_linen.withValues(alpha: 0.75), 0.022));
      for (var i = 0; i < 6; i++) {
        final y = .2 + i * .12;
        canvas.drawLine(
          at(.05, y),
          at(.1, y),
          stroke(_carpet.withValues(alpha: 0.7), 0.02),
        );
        canvas.drawLine(
          at(.9, y),
          at(.95, y),
          stroke(_carpet.withValues(alpha: 0.7), 0.02),
        );
      }
  }
}

/// How the plan looks in the current theme. The floor stays light at night, only dimmer: the
/// furniture and the counters are drawn for a light floor.
class PlanStyle {
  const PlanStyle._({
    required this.paper,
    required this.dim,
    required this.blank,
    required this.coordinates,
  });

  factory PlanStyle.of(BuildContext context) => context.night
      ? PlanStyle._(
          paper: const Color(0xFFD3D6DB),
          dim: 0.1,
          blank: const Color(0xFF9DA2AC),
          coordinates: context.colors.onSurfaceVariant,
        )
      : PlanStyle._(
          paper: Colors.white,
          dim: 0,
          blank: const Color(0xFFECEEF1),
          coordinates: context.colors.onSurfaceVariant,
        );

  /// What a cell fades towards when it is ruled out.
  final Color paper;

  /// How much black is mixed into the colours of the rooms.
  final double dim;

  /// The floor of a case nobody has opened yet.
  final Color blank;
  final Color coordinates;

  Color room(int index) => Color.lerp(
    Palette.rooms[index % Palette.rooms.length],
    Colors.black,
    dim,
  )!;
}

/// Paints the floor plan of a case: rooms, walls, furniture, the player's crosses and the
/// overlays that guide the eye. While a case is played, people are drawn above it as widgets.
class PlanPainter extends CustomPainter {
  PlanPainter({
    required this.puzzle,
    required this.style,
    this.gutter = 0,
    this.names = const [],
    this.marks = const {},
    this.notes = const {},
    this.notedCell,
    this.shaded = const {},
    this.highlighted,
    this.spotlight = false,
    this.clashes = const [],
    this.dropCell,
    this.dropAllowed = true,
    this.detailed = true,
    this.blank = false,
    this.people = const {},
  });

  final Puzzle puzzle;
  final PlanStyle style;

  /// Width of the strip that carries the column letters and row numbers. Zero hides them.
  final double gutter;
  final List<RoomName> names;
  final Set<int> marks;

  /// For each cell, the people noted as possible there, drawn as small counters.
  final Map<int, List<int>> notes;

  /// Cell whose notes are being written.
  final int? notedCell;

  /// Cells ruled out because their row or column is taken: their floor fades, so that the
  /// cells still open are the ones in full colour.
  final Set<int> shaded;

  /// When set, every other cell fades.
  final Set<int>? highlighted;

  /// Whether the highlighted cells also turn yellow, like the statement they come from.
  final bool spotlight;

  /// Pairs of cells whose occupants share a row or a column.
  final List<(int, int)> clashes;

  /// Cell under the person being dragged.
  final int? dropCell;
  final bool dropAllowed;

  /// False for the small picture of a case: rooms, walls and people only.
  final bool detailed;

  /// Draws the rooms without their colours.
  final bool blank;

  /// People to draw on the plan itself, by index, for the small picture of a case.
  final Map<int, int> people;

  Color _floor(int cell) {
    if (blank) return style.blank;
    final room = style.room(puzzle.roomOf[cell]);
    final lit = highlighted;
    if (lit != null) {
      if (!lit.contains(cell)) return Color.lerp(room, style.paper, 0.72)!;
      return spotlight
          ? Color.lerp(Palette.spot, Colors.black, style.dim)!
          : room;
    }
    return shaded.contains(cell) ? Color.lerp(room, style.paper, 0.68)! : room;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = puzzle.n;
    final s = (size.shortestSide - gutter) / n;
    final origin = Offset(gutter, gutter);
    final board = origin & Size(s * n, s * n);
    Rect cellRect(int cell) => Rect.fromLTWH(
      origin.dx + puzzle.colOf(cell) * s,
      origin.dy + puzzle.rowOf(cell) * s,
      s,
      s,
    );
    final lit = highlighted;

    canvas.save();
    canvas.clipRect(board);
    for (var c = 0; c < puzzle.cellCount; c++) {
      // Slightly larger than the cell, so that no gap shows between two cells of a room.
      canvas.drawRect(cellRect(c).inflate(0.5), Paint()..color = _floor(c));
    }

    // Thin lines between the cells of a same room.
    final thin = Paint()
      ..color = Palette.ink.withValues(alpha: detailed ? 0.2 : 0.12)
      ..strokeWidth = 1;
    // Walls between two rooms.
    final wall = Paint()
      ..color = Palette.ink
      ..strokeWidth = detailed
          ? math.max(2.5, s * 0.07)
          : math.max(1.5, s * 0.12)
      ..strokeCap = StrokeCap.square;
    void lines({required bool walls}) {
      for (var c = 0; c < puzzle.cellCount; c++) {
        final r = cellRect(c);
        if (puzzle.colOf(c) < n - 1 &&
            (puzzle.roomOf[c] != puzzle.roomOf[c + 1]) == walls) {
          canvas.drawLine(r.topRight, r.bottomRight, walls ? wall : thin);
        }
        if (puzzle.rowOf(c) < n - 1 &&
            (puzzle.roomOf[c] != puzzle.roomOf[c + n]) == walls) {
          canvas.drawLine(r.bottomLeft, r.bottomRight, walls ? wall : thin);
        }
      }
    }

    lines(walls: false);

    if (detailed) {
      final hatch = Paint()
        ..color = Palette.ink.withValues(alpha: 0.16)
        ..strokeWidth = 1;
      for (var c = 0; c < puzzle.cellCount; c++) {
        final f = puzzle.furniture[c];
        if (f == null) continue;
        final r = cellRect(c);
        if (f.blocking) {
          canvas.save();
          canvas.clipRect(r);
          for (var d = -s; d < s; d += s / 5) {
            canvas.drawLine(
              Offset(r.left + d, r.bottom),
              Offset(r.left + d + s, r.top),
              hatch,
            );
          }
          canvas.restore();
        }
        paintFurniture(canvas, r.deflate(s * 0.08), f);
        if (lit != null && !lit.contains(c)) {
          canvas.drawRect(
            r,
            Paint()..color = style.paper.withValues(alpha: 0.45),
          );
        }
      }
    }
    lines(walls: true);

    if (marks.isNotEmpty) {
      final cross = Paint()
        ..color = Palette.ink.withValues(alpha: 0.75)
        ..strokeWidth = math.max(1.8, s * 0.045)
        ..strokeCap = StrokeCap.round;
      for (final c in marks) {
        final r = cellRect(c).deflate(s * 0.35);
        canvas.drawLine(r.topLeft, r.bottomRight, cross);
        canvas.drawLine(r.topRight, r.bottomLeft, cross);
      }
    }

    if (notes.isNotEmpty) {
      final nameTop = math.max(3.5, s * 0.095);
      final named = {
        for (final name in names)
          for (final c in name.cells)
            c: math.min(nameTop + name.size * 1.1, s * 0.38),
      };
      for (final MapEntry(key: c, value: candidates) in notes.entries) {
        final faded = lit != null ? !lit.contains(c) : shaded.contains(c);
        _paintNotes(
          canvas,
          cellRect(c),
          candidates,
          under: named[c] ?? 0,
          faded: faded,
        );
      }
    }

    for (final (a, b) in clashes) {
      canvas.drawLine(
        cellRect(a).center,
        cellRect(b).center,
        Paint()
          ..color = Palette.error
          ..strokeWidth = math.max(3, s * 0.09),
      );
    }
    canvas.restore();

    canvas.drawRect(
      board.deflate(wall.strokeWidth / 2),
      wall..style = PaintingStyle.stroke,
    );

    for (final MapEntry(key: person, value: cell) in people.entries) {
      final roomy = s >= 16;
      paintPerson(
        canvas,
        cellRect(cell).center,
        s * (roomy ? 0.74 : 0.8),
        puzzle.people[person],
        letter: roomy,
      );
    }
    if (!detailed) return;

    for (final name in names) {
      final text = TextPainter(
        text: TextSpan(text: name.text, style: _nameStyle(name.size)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      text.paint(
        canvas,
        cellRect(name.start).topLeft +
            Offset(name.inset, math.max(3.5, s * 0.095)),
      );
      text.dispose();
    }
    if (gutter > 0) _paintCoordinates(canvas, s, origin);

    final noted = notedCell;
    if (noted != null) {
      final wide = math.max(3.0, s * 0.08);
      final r = cellRect(noted);
      Paint frame(Color color, double width) => Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width;
      canvas.drawRect(r, frame(Palette.ink, wide + 3));
      canvas.drawRect(r, frame(Palette.spot, wide));
    }

    final drop = dropCell;
    if (drop != null) {
      final r = cellRect(drop).deflate(s * 0.05);
      final color = dropAllowed ? Palette.spot : Palette.error;
      canvas.drawRect(r, Paint()..color = color.withValues(alpha: 0.6));
      canvas.drawRect(
        r,
        Paint()
          ..color = dropAllowed ? Palette.ink : Palette.error
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2, s * 0.05),
      );
    }
  }

  /// Small counters side by side: two to a row, or three when they are many. [under] is the
  /// height left free at the top for the name of the room.
  void _paintNotes(
    Canvas canvas,
    Rect cell,
    List<int> candidates, {
    required double under,
    required bool faded,
  }) {
    final s = cell.width;
    final columns = candidates.length > 4 ? 3 : 2;
    final rows = (candidates.length / columns).ceil();
    final area = Rect.fromLTRB(
      cell.left + s * 0.08,
      cell.top + math.max(under, s * 0.08),
      cell.right - s * 0.08,
      cell.bottom - s * 0.08,
    );
    final pitch = [
      s * 0.4,
      area.width / columns,
      area.height / rows,
    ].reduce(math.min);
    if (faded) {
      canvas.saveLayer(cell, Paint()..color = const Color(0x59000000));
    }
    for (final (i, person) in candidates.indexed) {
      final row = i ~/ columns;
      final inRow = math.min(columns, candidates.length - row * columns);
      paintPerson(
        canvas,
        area.center +
            Offset(
              (i % columns - (inRow - 1) / 2) * pitch,
              (row - (rows - 1) / 2) * pitch,
            ),
        pitch * 0.94,
        puzzle.people[person],
        letterShare: 0.62,
      );
    }
    if (faded) canvas.restore();
  }

  void _paintCoordinates(Canvas canvas, double s, Offset origin) {
    final textStyle = TextStyle(
      fontFamily: fontFamily,
      fontSize: 12,
      height: 1,
      fontWeight: FontWeight.w600,
      color: style.coordinates,
    );
    for (var i = 0; i < puzzle.n; i++) {
      for (final (label, center) in [
        (
          String.fromCharCode(0x41 + i),
          Offset(origin.dx + (i + 0.5) * s, gutter / 2),
        ),
        ('${i + 1}', Offset(gutter / 2, origin.dy + (i + 0.5) * s)),
      ]) {
        final text = TextPainter(
          text: TextSpan(text: label, style: textStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
        text.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(PlanPainter old) => true;
}

TextStyle _nameStyle(double size) => TextStyle(
  fontFamily: fontFamily,
  fontSize: size,
  height: 1.1,
  fontWeight: FontWeight.w600,
  color: Palette.ink,
);

/// The size of a person on the plan, and how much lower they stand in a cell that carries the
/// name of a room, both as a share of the cell.
const tokenShare = 0.66, tokenDrop = 0.15;

/// Where and how the name of a room is written on the plan.
class RoomName {
  const RoomName(this.text, this.size, this.start, this.inset, this.cells);
  final String text;
  final double size;

  /// The cell whose top left corner the name starts from.
  final int start;
  final double inset;

  /// Every cell the name runs over.
  final Set<int> cells;
}

/// Shorter and shorter spellings, for the rooms too narrow for the full name.
const _shortNames = {
  'Bibliothèque': ['Biblio.'],
  'Salle à manger': ['S. à manger', 'Manger'],
  'Salle de bain': ['S. de bain', 'Bain'],
};

/// Places each room's name along a stretch of the room that has no furniture: the first one
/// wide enough for the full name, or else for a shorter form. When none fits, the shortest
/// is set smaller along the widest stretch.
List<RoomName> layoutRoomNames(Puzzle puzzle, double s) {
  final n = puzzle.n;
  final size = (s * 0.19).clamp(8.5, 13.0);
  double widthOf(String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: _nameStyle(size)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  RoomName place(int room) {
    // The free stretches of the room: first cell and number of cells.
    final runs = <(int, int)>[];
    bool free(int c) => puzzle.roomOf[c] == room && puzzle.furniture[c] == null;
    for (var c = 0; c < puzzle.cellCount; c++) {
      if (!free(c) || (puzzle.colOf(c) > 0 && free(c - 1))) continue;
      var run = 1;
      while (puzzle.colOf(c) + run < n && free(c + run)) {
        run++;
      }
      runs.add((c, run));
    }
    // A room entirely furnished still gets its name, in its first cell.
    if (runs.isEmpty) runs.add((puzzle.roomOf.indexOf(room), 1));

    final full = puzzle.rooms[room];
    final spellings = [full, ...?_shortNames[full]];
    final inset = math.max(5.0, s * 0.12);
    RoomName at(int start, String text, double width, double size) =>
        RoomName(text, size, start, inset, {
          for (var i = 0; i < ((inset + width) / s).ceil(); i++)
            if (puzzle.colOf(start) + i < n) start + i,
        });
    for (final text in spellings) {
      final width = widthOf(text);
      for (final (start, run) in runs) {
        if (run * s >= width + inset * 1.5) return at(start, text, width, size);
      }
    }
    final (start, run) = runs.reduce((a, b) => b.$2 > a.$2 ? b : a);
    final room4 = run * s - inset * 1.6;
    final shortest = spellings.last;
    return at(start, shortest, room4, size * room4 / widthOf(shortest));
  }

  return [for (var room = 0; room < puzzle.rooms.length; room++) place(room)];
}

/// A small picture of a plan, with whoever stands on it.
class MiniPlan extends StatelessWidget {
  const MiniPlan(
    this.puzzle, {
    super.key,
    this.people = const {},
    this.blank = false,
    this.shaded = const {},
    this.highlighted,
    this.spotlight = false,
  });

  final Puzzle puzzle;
  final Map<int, int> people;
  final bool blank;
  final Set<int> shaded;
  final Set<int>? highlighted;
  final bool spotlight;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: RepaintBoundary(
      child: CustomPaint(
        painter: PlanPainter(
          puzzle: puzzle,
          style: PlanStyle.of(context),
          detailed: false,
          blank: blank,
          people: people,
          shaded: shaded,
          highlighted: highlighted,
          spotlight: spotlight,
        ),
      ),
    ),
  );
}

/// A piece of furniture drawn on its own, for the legend.
class FurnitureIcon extends StatelessWidget {
  const FurnitureIcon(this.furniture, {super.key, this.size = 40});

  final Furniture furniture;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _FurniturePainter(furniture, PlanStyle.of(context).room(0)),
  );
}

class _FurniturePainter extends CustomPainter {
  const _FurniturePainter(this.furniture, this.floor);
  final Furniture furniture;
  final Color floor;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = Offset.zero & size;
    canvas.drawRect(cell, Paint()..color = floor);
    paintFurniture(canvas, cell.deflate(size.width * 0.06), furniture);
  }

  @override
  bool shouldRepaint(_FurniturePainter old) =>
      old.furniture != furniture || old.floor != floor;
}
