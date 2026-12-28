import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../model/puzzle.dart';
import 'theme.dart';

enum TokenRing { none, selected, error }

/// The round badge that stands for a person, on the plan and everywhere a person is named.
class PersonToken extends StatelessWidget {
  const PersonToken(
    this.person, {
    super.key,
    required this.size,
    this.ring = TokenRing.none,
    this.lifted = false,
  });

  final Person person;
  final double size;
  final TokenRing ring;

  /// Drawn with a deeper shadow, while it is carried under the finger.
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final ringColor = switch (ring) {
      TokenRing.none => null,
      TokenRing.selected => Palette.brass,
      TokenRing.error => Palette.bad,
    };
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.person(person),
          border: person.isVictim
              ? null
              : Border.all(
                  color: Colors.white.withValues(alpha: 0.92),
                  width: math.max(1.5, size * 0.06),
                ),
          boxShadow: [
            if (ringColor != null)
              BoxShadow(
                color: ringColor,
                spreadRadius: math.max(2.5, size * 0.09),
              ),
            BoxShadow(
              color: Colors.black.withValues(alpha: lifted ? 0.5 : 0.35),
              blurRadius: lifted ? 14 : 3,
              offset: Offset(0, lifted ? 8 : 1.5),
            ),
          ],
        ),
        child: CustomPaint(
          painter: person.isVictim
              ? _DashedRing(math.max(1.5, size * 0.06))
              : null,
          child: Center(
            child: Text(
              person.initial,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: Fonts.body,
                fontSize: size * 0.46,
                height: 1,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The victim's badge has a dashed rim, so that it stands apart without relying on colour.
class _DashedRing extends CustomPainter {
  const _DashedRing(this.width);
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final rect = (Offset.zero & size).deflate(width / 2);
    const dashes = 14;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        rect,
        i * 2 * math.pi / dashes,
        math.pi / dashes * 1.1,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedRing old) => old.width != width;
}
