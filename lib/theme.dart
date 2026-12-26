import 'package:flutter/material.dart';

/// Vert sombre de la marque, aussi dans l'icône.
const brandColor = Color(0xFF166534);

ThemeData appTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final colors = ColorScheme.fromSeed(
    seedColor: brandColor,
    brightness: brightness,
    primary: light ? brandColor : null,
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
