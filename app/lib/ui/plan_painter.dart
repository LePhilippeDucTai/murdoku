import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:material_ui/material_ui.dart';

import '../model/puzzle.dart';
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

/// Paints the floor plan of a case: rooms, walls, furniture, the player's crosses and the
/// overlays that guide the eye. People are drawn above it as widgets.
class PlanPainter extends CustomPainter {
  PlanPainter({
    required this.puzzle,
    this.gutter = 0,
    this.marks = const {},
    this.shaded = const {},
    this.highlighted,
    this.dropCell,
    this.dropAllowed = true,
    this.ringHighlighted = true,
    this.detailed = true,
  });

  final Puzzle puzzle;

  /// Width of the strip that carries the column letters and row numbers. Zero hides them.
  final double gutter;
  final Set<int> marks;
  final Set<int> shaded;

  /// When set, every other cell is veiled.
  final Set<int>? highlighted;

  /// Cell under the person being dragged.
  final int? dropCell;
  final bool dropAllowed;

  /// Whether the highlighted cells are also outlined, on top of the others being veiled.
  final bool ringHighlighted;

  /// False for the small preview of a case: rooms and walls only.
  final bool detailed;

  @override
  void paint(Canvas canvas, Size size) {
    final n = puzzle.n;
    final s = (size.shortestSide - gutter) / n;
    final origin = Offset(gutter, gutter);
    final board = origin & Size(s * n, s * n);
    final corner = Radius.circular(detailed ? math.min(10, s * 0.2) : s * 0.35);
    Rect cellRect(int cell) => Rect.fromLTWH(
      origin.dx + puzzle.colOf(cell) * s,
      origin.dy + puzzle.rowOf(cell) * s,
      s,
      s,
    );

    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(board, corner));
    canvas.drawRect(board, Paint()..color = Palette.paper);
    for (var c = 0; c < puzzle.cellCount; c++) {
      canvas.drawRect(
        cellRect(c).inflate(0.5),
        Paint()..color = Palette.room(puzzle.roomOf[c]),
      );
    }

    if (detailed) {
      final hatch = Paint()
        ..color = Palette.wall.withValues(alpha: 0.13)
        ..strokeWidth = 1;
      for (var c = 0; c < puzzle.cellCount; c++) {
        final f = puzzle.furniture[c];
        if (f == null) continue;
        final r = cellRect(c);
        if (f.blocking) {
          canvas.save();
          canvas.clipRect(r);
          canvas.drawRect(
            r,
            Paint()..color = Palette.wall.withValues(alpha: 0.1),
          );
          for (var d = -s; d < s; d += s / 5) {
            canvas.drawLine(
              Offset(r.left + d, r.bottom),
              Offset(r.left + d + s, r.top),
              hatch,
            );
          }
          canvas.restore();
        }
        paintFurniture(canvas, r.deflate(s * 0.06), f);
      }
    }

    // Thin lines between the cells of a same room.
    final thin = Paint()
      ..color = Palette.wall.withValues(alpha: detailed ? 0.16 : 0.1)
      ..strokeWidth = 1;
    for (var c = 0; c < puzzle.cellCount; c++) {
      final r = cellRect(c);
      if (puzzle.colOf(c) < n - 1 && puzzle.roomOf[c] == puzzle.roomOf[c + 1]) {
        canvas.drawLine(r.topRight, r.bottomRight, thin);
      }
      if (puzzle.rowOf(c) < n - 1 && puzzle.roomOf[c] == puzzle.roomOf[c + n]) {
        canvas.drawLine(r.bottomLeft, r.bottomRight, thin);
      }
    }

    if (shaded.isNotEmpty) {
      final veil = Paint()..color = Palette.ink.withValues(alpha: 0.17);
      for (final c in shaded) {
        canvas.drawRect(cellRect(c), veil);
      }
    }
    final lit = highlighted;
    if (lit != null) {
      final veil = Paint()..color = Palette.ink.withValues(alpha: 0.58);
      for (var c = 0; c < puzzle.cellCount; c++) {
        if (!lit.contains(c)) canvas.drawRect(cellRect(c), veil);
      }
    }

    if (marks.isNotEmpty) {
      final cross = Paint()
        ..color = const Color(0xFF9A2F2A).withValues(alpha: 0.85)
        ..strokeWidth = math.max(2, s * 0.07)
        ..strokeCap = StrokeCap.round;
      for (final c in marks) {
        final r = cellRect(c).deflate(s * 0.33);
        canvas.drawLine(r.topLeft, r.bottomRight, cross);
        canvas.drawLine(r.topRight, r.bottomLeft, cross);
      }
    }
    canvas.restore();

    // Walls: between two rooms, and around the house.
    final wall = Paint()
      ..color = Palette.wall
      ..strokeWidth = detailed
          ? math.max(2.5, s * 0.075)
          : math.max(1.2, s * 0.14)
      ..strokeCap = StrokeCap.round;
    for (var c = 0; c < puzzle.cellCount; c++) {
      final r = cellRect(c);
      if (puzzle.colOf(c) < n - 1 && puzzle.roomOf[c] != puzzle.roomOf[c + 1]) {
        canvas.drawLine(r.topRight, r.bottomRight, wall);
      }
      if (puzzle.rowOf(c) < n - 1 && puzzle.roomOf[c] != puzzle.roomOf[c + n]) {
        canvas.drawLine(r.bottomLeft, r.bottomRight, wall);
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        board.deflate(wall.strokeWidth / 2 - 0.5),
        corner,
      ),
      wall..style = PaintingStyle.stroke,
    );
    if (!detailed) return;

    if (lit != null && ringHighlighted) {
      final ring = Paint()
        ..color = Palette.brass
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, s * 0.06);
      for (final c in lit) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            cellRect(c).deflate(s * 0.09),
            Radius.circular(s * 0.14),
          ),
          ring,
        );
      }
    }

    _paintRoomNames(canvas, s, cellRect);
    if (gutter > 0) _paintCoordinates(canvas, s, origin);

    final drop = dropCell;
    if (drop != null) {
      final color = dropAllowed ? Palette.brass : Palette.bad;
      final r = RRect.fromRectAndRadius(
        cellRect(drop).deflate(s * 0.05),
        Radius.circular(s * 0.16),
      );
      canvas.drawRRect(r, Paint()..color = color.withValues(alpha: 0.28));
      canvas.drawRRect(
        r,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.5, s * 0.07),
      );
    }
  }

  void _paintRoomNames(Canvas canvas, double s, Rect Function(int) cellRect) =>
      paintRoomNames(canvas, puzzle, s, cellRect);

  void _paintCoordinates(Canvas canvas, double s, Offset origin) {
    final style = TextStyle(
      fontFamily: Fonts.body,
      fontSize: math.min(12, gutter * 0.62),
      fontWeight: FontWeight.w600,
      color: Palette.muted,
    );
    for (var i = 0; i < puzzle.n; i++) {
      for (final (label, center) in [
        (
          String.fromCharCode(0x41 + i),
          Offset(origin.dx + (i + 0.5) * s, gutter / 2),
        ),
        ('${i + 1}', Offset(gutter / 2 - 1, origin.dy + (i + 0.5) * s)),
      ]) {
        final text = TextPainter(
          text: TextSpan(text: label, style: style),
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

/// A piece of furniture drawn on its own, for the legend.
class FurnitureIcon extends StatelessWidget {
  const FurnitureIcon(this.furniture, {super.key, this.size = 40});

  final Furniture furniture;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Palette.rooms[0],
          borderRadius: BorderRadius.circular(size * 0.2),
        ),
        child: CustomPaint(painter: _FurniturePainter(furniture)),
      ),
    );
  }
}

class _FurniturePainter extends CustomPainter {
  const _FurniturePainter(this.furniture);
  final Furniture furniture;

  @override
  void paint(Canvas canvas, Size size) => paintFurniture(
    canvas,
    (Offset.zero & size).deflate(size.width * 0.06),
    furniture,
  );

  @override
  bool shouldRepaint(_FurniturePainter old) => old.furniture != furniture;
}

/// Writes each room's name along a stretch of the room that has no furniture: the first one
/// wide enough for the whole name, or failing that the widest one.
///
/// With [under], only the names that start on one of these cells are written, each on a tag of
/// the room's colour: this is how a name stays readable above the person standing on it.
/// [lit] is the set of cells the plan is currently showing at full brightness, if it dims any.
void paintRoomNames(
  Canvas canvas,
  Puzzle puzzle,
  double s,
  Rect Function(int) cellRect, {
  Set<int>? under,
  Set<int>? lit,
}) {
  final n = puzzle.n;
  final style = TextStyle(
    fontFamily: Fonts.body,
    fontSize: (s * 0.2).clamp(7.0, 10.5),
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
    color: Palette.paperInk.withValues(alpha: 0.78),
  );
  for (var room = 0; room < puzzle.rooms.length; room++) {
    final text = TextPainter(
      text: TextSpan(text: puzzle.rooms[room].toUpperCase(), style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '\u2026',
    )..layout();
    final needed = text.width + s * 0.16;
    int? start;
    var length = 0;
    var fits = false;
    for (var c = 0; c < puzzle.cellCount && !fits; c++) {
      if (puzzle.roomOf[c] != room || puzzle.furniture[c] != null) continue;
      if (puzzle.colOf(c) > 0 &&
          puzzle.roomOf[c - 1] == room &&
          puzzle.furniture[c - 1] == null) {
        continue;
      }
      var run = 1;
      while (puzzle.colOf(c) + run < n &&
          puzzle.roomOf[c + run] == room &&
          puzzle.furniture[c + run] == null) {
        run++;
      }
      fits = run * s >= needed;
      if (fits || run > length) {
        start = c;
        length = run;
      }
    }
    // A room entirely furnished still gets its name, in its first cell.
    start ??= puzzle.roomOf.indexOf(room);
    if (!fits) {
      // Too long for the room: smaller type first, and an ellipsis only as a last resort.
      final room4 = math.max(length, 1) * s - s * 0.14;
      final size = style.fontSize! * room4 / (needed - s * 0.16);
      text.text = TextSpan(
        text: puzzle.rooms[room].toUpperCase(),
        style: style.copyWith(
          fontSize: math.max(size - 0.1, 6.0),
          letterSpacing: 0.1,
        ),
      );
      text.layout(maxWidth: room4);
    }
    // A name that had to shrink starts closer to the wall, to keep clear of the far one.
    final inset = fits ? s * 0.1 : s * 0.06;
    final at = cellRect(start).topLeft + Offset(inset, s * 0.07);
    final covered = ((inset + text.width) / s).ceil().clamp(1, n);
    final hidden =
        under != null &&
        [for (var i = 0; i < covered; i++) start + i].any(under.contains);
    if (under == null || hidden) {
      if (hidden) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            (at & text.size).inflate(s * 0.045),
            Radius.circular(s * 0.07),
          ),
          Paint()
            ..color = lit == null || lit.contains(start)
                ? Palette.room(room).withValues(alpha: 0.94)
                // In a room the plan has dimmed, the tag is dimmed like the floor.
                : Color.alphaBlend(
                    Palette.ink.withValues(alpha: 0.5),
                    Palette.room(room),
                  ),
        );
      }
      text.paint(canvas, at);
    }
    text.dispose();
  }
}

/// The room names hidden by a person, written again above them.
class RoomTagsPainter extends CustomPainter {
  RoomTagsPainter({
    required this.puzzle,
    required this.gutter,
    required this.occupied,
    this.lit,
  });

  final Puzzle puzzle;
  final double gutter;
  final Set<int> occupied;
  final Set<int>? lit;

  @override
  void paint(Canvas canvas, Size size) {
    final s = (size.width - gutter) / puzzle.n;
    paintRoomNames(
      canvas,
      puzzle,
      s,
      (c) =>
          Offset(gutter + puzzle.colOf(c) * s, gutter + puzzle.rowOf(c) * s) &
          Size.square(s),
      under: occupied,
      lit: lit,
    );
  }

  @override
  bool shouldRepaint(RoomTagsPainter old) =>
      old.puzzle != puzzle ||
      old.gutter != gutter ||
      !setEquals(old.occupied, occupied) ||
      !setEquals(old.lit, lit);
}
