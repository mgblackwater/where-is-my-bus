import 'package:flutter/material.dart';

/// The app's single seed colour; light and dark schemes come from it.
const Color kSeedColor = Color(0xFF1976D2);

/// Light or dark theme. [dynamicScheme] is Material You on Android 12+.
ThemeData buildTheme(Brightness brightness, {ColorScheme? dynamicScheme}) {
  final scheme =
      dynamicScheme ??
      ColorScheme.fromSeed(seedColor: kSeedColor, brightness: brightness);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
  );
}
