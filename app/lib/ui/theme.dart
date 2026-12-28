import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../model/puzzle.dart';

/// The colours that carry meaning. Everything around the plan is black on white (or the reverse
/// at night), so that colour is only ever found on rooms, on people, and in three signals:
/// yellow is what the player is looking at, black is what they can do, red is what is wrong.
abstract final class Palette {
  static const ink = Color(0xFF15171B);

  /// The yellow of crime paperbacks: the cover, and the highlighter on a statement.
  static const spot = Color(0xFFFFD21F);

  /// Errors drawn on the plan, whose floor is light in both themes.
  static const error = Color(0xFFC8102E);

  static const rooms = [
    Color(0xFFF0D7A4),
    Color(0xFFB2DDA8),
    Color(0xFFA5D0F0),
    Color(0xFFF6B7C5),
    Color(0xFFCBB9EE),
    Color(0xFFF9BF97),
    Color(0xFF9ADBD0),
    Color(0xFFC6CEDA),
  ];

  /// One colour per suspect of the recurring cast, in alphabetical order. White lettering
  /// reads on all of them (5:1 or more), and none can be taken for the red of an error.
  static const cast = [
    Color(0xFFBE2F74),
    Color(0xFF1F5FB8),
    Color(0xFF2C7A35),
    Color(0xFF946000),
    Color(0xFF7A3FA8),
    Color(0xFF00767F),
    Color(0xFFB84A12),
    Color(0xFF46546A),
    Color(0xFF5E3A2C),
  ];

  static Color person(Person p) =>
      p.isVictim ? Colors.white : cast[p.castIndex % cast.length];
}

/// The one typeface of the app. Hierarchy comes from size and weight alone.
const fontFamily = 'Libre Franklin';

/// The one corner radius of buttons, rows and highlights. The plan has square corners.
const corner = Radius.circular(8);
const rounded = BorderRadius.all(corner);

extension ThemeShortcuts on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  bool get night => Theme.of(this).brightness == Brightness.dark;
}

/// Transparent system bars, with icons that read on the screen behind them.
SystemUiOverlayStyle systemBars(BuildContext context) {
  final icons = context.night ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: icons,
    statusBarBrightness: context.night ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: icons,
  );
}

const _day = ColorScheme.light(
  primary: Palette.ink,
  onPrimary: Colors.white,
  secondary: Palette.spot,
  onSecondary: Palette.ink,
  // The cover: the band that carries the title and the current case.
  secondaryContainer: Palette.spot,
  onSecondaryContainer: Palette.ink,
  surface: Colors.white,
  onSurface: Palette.ink,
  onSurfaceVariant: Color(0xFF5A5F69),
  surfaceContainer: Color(0xFFF1F2F4),
  outline: Color(0xFF868B95),
  outlineVariant: Color(0xFFDFE1E5),
  error: Palette.error,
);

const _night = ColorScheme.dark(
  primary: Color(0xFFF3F4F6),
  onPrimary: Palette.ink,
  secondary: Palette.spot,
  onSecondary: Palette.ink,
  // A full yellow band would dazzle in the dark.
  secondaryContainer: Color(0xFF24272D),
  onSecondaryContainer: Color(0xFFF3F4F6),
  surface: Palette.ink,
  onSurface: Color(0xFFF3F4F6),
  onSurfaceVariant: Color(0xFFA8ADB7),
  surfaceContainer: Color(0xFF24272D),
  outline: Color(0xFF7A808B),
  outlineVariant: Color(0xFF34383F),
  error: Color(0xFFFF8379),
);

ThemeData buildTheme(Brightness brightness) {
  final scheme = brightness == Brightness.dark ? _night : _day;
  TextStyle type(double size, FontWeight weight, double height) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: weight,
    height: height,
    // Stated everywhere: Material's own defaults would space the letters out.
    letterSpacing: 0,
    color: scheme.onSurface,
  );
  final button = type(16, FontWeight.w700, 1.2);
  const shape = RoundedRectangleBorder(borderRadius: rounded);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: fontFamily,
    textTheme: TextTheme(
      displaySmall: type(
        34,
        FontWeight.w800,
        1.05,
      ).copyWith(letterSpacing: -0.7),
      headlineSmall: type(
        24,
        FontWeight.w800,
        1.15,
      ).copyWith(letterSpacing: -0.3),
      titleLarge: type(18, FontWeight.w700, 1.2),
      titleMedium: type(16, FontWeight.w600, 1.3),
      titleSmall: type(14, FontWeight.w600, 1.25),
      bodyLarge: type(16, FontWeight.w400, 1.4),
      bodyMedium: type(15, FontWeight.w400, 1.35),
      bodySmall: type(
        13,
        FontWeight.w400,
        1.35,
      ).copyWith(color: scheme.onSurfaceVariant),
      labelLarge: button,
      labelMedium: type(12, FontWeight.w600, 1.2),
      labelSmall: type(12, FontWeight.w400, 1.2),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      toolbarHeight: 52,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: scheme.outline,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: corner),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: shape,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: shape,
        textStyle: button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outline),
        shape: shape,
        textStyle: button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: scheme.onSurface,
        shape: shape,
        textStyle: button,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
  );
}
