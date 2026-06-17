import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData dark({
    required Color seedColor,
    required bool compactUi,
    required double textScale,
  }) {
    return _buildTheme(
      brightness: Brightness.dark,
      seedColor: seedColor,
      compactUi: compactUi,
      textScale: textScale,
    );
  }

  static ThemeData light({
    required Color seedColor,
    required bool compactUi,
    required double textScale,
  }) {
    return _buildTheme(
      brightness: Brightness.light,
      seedColor: seedColor,
      compactUi: compactUi,
      textScale: textScale,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color seedColor,
    required bool compactUi,
    required double textScale,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );

    final baseTheme = ThemeData(
      brightness: brightness,
    );
    final baseTextTheme = baseTheme.textTheme;
    final basePrimaryTextTheme = baseTheme.primaryTextTheme;
    final isDark = brightness == Brightness.dark;
    final radius = compactUi ? 6.0 : 8.0;
    final outline = isDark
        ? Colors.white.withAlpha((.12 * 255).round())
        : AppColors.line;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? AppColors.ink : AppColors.canvas,
      fontFamily: 'Roboto',
      visualDensity: compactUi ? VisualDensity.compact : VisualDensity.standard,
      textTheme: baseTextTheme,
      primaryTextTheme: basePrimaryTextTheme,
      cardTheme: CardThemeData(
        color: isDark ? AppColors.graphite : AppColors.paper,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: isDark ? AppColors.ink : AppColors.canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withAlpha((.06 * 255).round())
            : AppColors.paper,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: compactUi ? 12 : 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: seedColor, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? Colors.white.withAlpha((.08 * 255).round())
            : scheme.surfaceContainerHighest,
        side: BorderSide(color: outline),
        labelStyle: TextStyle(color: scheme.onSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors.graphite : AppColors.paper,
        indicatorColor: seedColor.withAlpha((.18 * 255).round()),
        elevation: 0,
        height: compactUi ? 62 : 68,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: states.contains(WidgetState.selected) ? 24 : 22,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compactUi ? 16 : 20,
            vertical: compactUi ? 12 : 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compactUi ? 16 : 20,
            vertical: compactUi ? 12 : 14,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
