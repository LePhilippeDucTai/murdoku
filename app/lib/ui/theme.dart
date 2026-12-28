import 'package:material_ui/material_ui.dart';

import '../model/puzzle.dart';

/// Colours of the app: a dark study around a floor plan drawn on warm paper.
abstract final class Palette {
  static const ink = Color(0xFF15121B);
  static const surface = Color(0xFF201C29);
  static const raised = Color(0xFF2B2637);
  static const outline = Color(0xFF3F3850);
  static const text = Color(0xFFF4EDDF);
  static const muted = Color(0xFFA9A1B8);
  static const brass = Color(0xFFE3B55A);
  static const onBrass = Color(0xFF2A1F06);
  static const bad = Color(0xFFEA6A57);
  static const good = Color(0xFF63C990);
  static const stamp = Color(0xFFD9483B);

  static const paper = Color(0xFFF5ECD9);
  static const wall = Color(0xFF2A2230);
  static const paperInk = Color(0xFF3A2F2A);

  static const rooms = [
    Color(0xFFEBDAB6),
    Color(0xFFCDDFBE),
    Color(0xFFBFD7E8),
    Color(0xFFE8C8CF),
    Color(0xFFD9CDEA),
    Color(0xFFF2E3AB),
    Color(0xFFC4E4DC),
    Color(0xFFECD1B6),
  ];

  /// One colour per suspect of the recurring cast, in alphabetical order.
  static const cast = [
    Color(0xFFC2402F),
    Color(0xFF2A74A8),
    Color(0xFF238A52),
    Color(0xFFB8780F),
    Color(0xFF8142A0),
    Color(0xFF14806B),
    Color(0xFFA5480B),
    Color(0xFF35485E),
  ];
  static const victim = Color(0xFF4B4756);

  static Color room(int index) => rooms[index % rooms.length];
  static Color person(Person p) =>
      p.isVictim ? victim : cast[p.castIndex % cast.length];
  static Color level(Level l) => switch (l) {
    Level.easy => const Color(0xFF7FD6A0),
    Level.medium => const Color(0xFFEBC76D),
    Level.hard => const Color(0xFFF08270),
  };
}

abstract final class Fonts {
  static const body = 'Inter';
  static const display = 'Playfair Display';
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: Palette.brass,
    onPrimary: Palette.onBrass,
    secondary: Palette.brass,
    onSecondary: Palette.onBrass,
    surface: Palette.ink,
    onSurface: Palette.text,
    surfaceContainerLow: Palette.surface,
    surfaceContainer: Palette.surface,
    surfaceContainerHigh: Palette.raised,
    surfaceContainerHighest: Palette.raised,
    outline: Palette.outline,
    outlineVariant: Palette.outline,
    error: Palette.bad,
  );
  const body = TextStyle(
    fontFamily: Fonts.body,
    color: Palette.text,
    height: 1.35,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.ink,
    fontFamily: Fonts.body,
    splashFactory: InkSparkle.splashFactory,
    textTheme: TextTheme(
      displaySmall: body.copyWith(
        fontFamily: Fonts.display,
        fontSize: 40,
        fontWeight: FontWeight.w800,
        height: 1.05,
      ),
      headlineSmall: body.copyWith(
        fontFamily: Fonts.display,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.15,
      ),
      titleLarge: body.copyWith(
        fontFamily: Fonts.display,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
      titleMedium: body.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
      titleSmall: body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      bodyLarge: body.copyWith(fontSize: 16),
      bodyMedium: body.copyWith(fontSize: 14.5),
      bodySmall: body.copyWith(fontSize: 12.5, color: Palette.muted),
      labelLarge: body.copyWith(fontSize: 14.5, fontWeight: FontWeight.w600),
      labelMedium: body.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
      labelSmall: body.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.ink,
      foregroundColor: Palette.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Palette.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: Palette.outline,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: Fonts.body,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: Palette.text,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: Fonts.body,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? Palette.onBrass : Palette.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? Palette.brass : Palette.raised,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Palette.outline),
    ),
    dividerTheme: const DividerThemeData(
      color: Palette.outline,
      thickness: 1,
      space: 1,
    ),
  );
}
