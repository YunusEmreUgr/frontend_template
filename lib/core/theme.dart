import 'package:flutter/material.dart';
import '../app_config.dart';

ThemeData buildTheme(Brightness brightness) {
  final colors = ColorScheme.fromSeed(seedColor: AppConfig.seedColor, brightness: brightness);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConfig.radius));
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(AppConfig.radius), borderSide: BorderSide(color: colors.outlineVariant));
  return ThemeData(
    colorScheme: colors,
    appBarTheme: const AppBarTheme(centerTitle: false),
    cardTheme: CardThemeData(elevation: 0, margin: EdgeInsets.zero, color: colors.surfaceContainerLow, shape: shape, clipBehavior: Clip.antiAlias),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(64, 50), shape: shape)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(64, 50), shape: shape, side: BorderSide(color: colors.outlineVariant))),
    inputDecorationTheme: InputDecorationTheme(border: border, enabledBorder: border, filled: true, fillColor: colors.surfaceContainerLowest),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: shape),
  );
}
