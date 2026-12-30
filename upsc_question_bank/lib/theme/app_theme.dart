import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/design/design_tokens.dart';

const navy = Color(0xFF142D50);
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF6366F1),
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA),
        onPrimary: dark ? const Color(0xFF101725) : Colors.white,
        onSurface: dark ? const Color(0xFFF8FAFC) : const Color(0xFF172033),
        onSurfaceVariant: dark
            ? const Color(0xFFA7B4CA)
            : const Color(0xFF526176),
        surface: dark ? const Color(0xFF192336) : Colors.white,
        surfaceContainerLow: dark ? const Color(0xFF151E2D) : const Color(0xFFF9FAFE),
        surfaceContainer: dark ? const Color(0xFF1B2639) : const Color(0xFFEFF2F8),
        surfaceContainerHighest: dark ? const Color(0xFF28354A) : const Color(0xFFE5EAF3),
        primaryContainer: dark ? const Color(0xFF303B65) : const Color(0xFFE4E7FF),
        onPrimaryContainer: dark ? const Color(0xFFE6E9FF) : const Color(0xFF32317B),
        outlineVariant: dark ? const Color(0xFF35435A) : const Color(0xFFDDE4EF),
        outline: dark ? const Color(0xFF8492AA) : const Color(0xFF65738C),

      );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: dark
        ? const Color(0xFF101725)
        : const Color(0xFFF5F7FC),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF101725) : const Color(0xFFF5F7FC),
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 56,
      systemOverlayStyle: dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StudyDesign.cardRadius),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      filled: true,
      fillColor: scheme.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(StudyDesign.cardRadius),
        borderSide: BorderSide(
          color: dark ? const Color(0xFF334155) : const Color(0xFFDCE2EC),
        ),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(StudyDesign.cardRadius),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.surfaceContainerHighest,
      linearMinHeight: 5,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.60)),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      textColor: scheme.onSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StudyDesign.iconRadius),
      ),
    ),
    splashFactory: InkRipple.splashFactory,
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, StudyDesign.controlHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudyDesign.cardRadius),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: dark ? const Color(0xFF5754CB) : scheme.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, StudyDesign.controlHeight),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(StudyDesign.cardRadius)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: dark ? const Color(0xFF30365E) : const Color(0xFFE7E9FF),
      height: 66,
      elevation: 0,
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.onSurface)),

    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      modalBackgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    textTheme: base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 20,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(height: 1.4, color: scheme.onSurfaceVariant),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.45),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.5),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}

final appTheme = buildTheme(Brightness.light);
final darkAppTheme = buildTheme(Brightness.dark);
