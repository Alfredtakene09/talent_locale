import 'package:flutter/material.dart';

const brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  // Assez foncés pour que le texte blanc reste lisible.
  colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
);

ThemeData appTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xFF6366F1),
    brightness: brightness,
    primary: light ? const Color(0xFF4F46E5) : null,
  );
  final button =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const buttonSize = Size(64, 48);
  return ThemeData(
    colorScheme: colors,
    appBarTheme: const AppBarTheme(centerTitle: true),
    cardTheme: CardThemeData(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      elevation: light ? 2 : 0,
      color: light ? Colors.white : colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, shape: button),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: buttonSize, shape: button),
    ),
  );
}
