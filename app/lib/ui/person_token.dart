import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../model/puzzle.dart';
import 'theme.dart';

enum TokenRing { none, selected, error }

/// Draws the round counter that stands for a person. Suspects are solid colours; the victim is
/// white with a black rim, so that it stands apart without relying on colour.
void paintPerson(
  Canvas canvas,
  Offset center,
  double size,
  Person person, {
  TokenRing ring = TokenRing.none,
  bool letter = true,
  double letterShare = 0.5,
}) {
  final radius = size / 2;
  Paint fill(Color c) => Paint()..color = c;
  if (ring != TokenRing.none) {
    final wide = math.max(2.5, size * 0.1);
    final error = ring == TokenRing.error;
    canvas.drawCircle(
      center,
      radius + wide + (error ? 0 : 1),
      fill(error ? Palette.error : Palette.ink),
    );
    if (!error) canvas.drawCircle(center, radius + wide, fill(Palette.spot));
  }
  final rim = math.max(1.0, size * (person.isVictim ? 0.09 : 0.06));
  canvas.drawCircle(
    center,
    radius,
    fill(person.isVictim ? Palette.ink : Colors.white),
  );
  canvas.drawCircle(center, radius - rim, fill(Palette.person(person)));
  if (letter) {
    _paintInitial(
      canvas,
      center,
      size,
      person,
      person.isVictim ? Palette.ink : Colors.white,
      share: letterShare,
    );
  }
}

void _paintInitial(
  Canvas canvas,
  Offset center,
  double size,
  Person person,
  Color color, {
  double share = 0.5,
}) {
  final text = TextPainter(
    text: TextSpan(
      text: person.initial,
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: size * share,
        height: 1,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
  text.dispose();
}

/// The counter of a person, on the plan and everywhere a person is named.
class PersonToken extends StatelessWidget {
  const PersonToken(
    this.person, {
    super.key,
    required this.size,
    this.ring = TokenRing.none,
    this.lifted = false,
    this.emptySlot,
  });

  final Person person;
  final double size;
  final TokenRing ring;

  /// Drawn with a shadow, while it is carried under the finger.
  final bool lifted;

  /// When set, only the outline of the counter is drawn, in this colour: the counter itself is
  /// out on the plan.
  final Color? emptySlot;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _TokenPainter(person, ring, lifted, emptySlot),
  );
}

class _TokenPainter extends CustomPainter {
  const _TokenPainter(this.person, this.ring, this.lifted, this.emptySlot);
  final Person person;
  final TokenRing ring;
  final bool lifted;
  final Color? emptySlot;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final slot = emptySlot;
    if (slot != null) {
      canvas.drawCircle(
        center,
        size.width / 2 - 1,
        Paint()
          ..color = slot
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _paintInitial(canvas, center, size.width, person, slot);
      return;
    }
    if (lifted) {
      canvas.drawCircle(
        center + const Offset(0, 6),
        size.width / 2,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }
    paintPerson(canvas, center, size.width, person, ring: ring);
  }

  @override
  bool shouldRepaint(_TokenPainter old) =>
      old.person != person ||
      old.ring != ring ||
      old.lifted != lifted ||
      old.emptySlot != emptySlot;
}
