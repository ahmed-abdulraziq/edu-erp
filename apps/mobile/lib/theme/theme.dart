import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// سمة التطبيق من الرموز التصميمية المشتركة مع البوابة (packages/design-tokens).
ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: EduColors.primary).copyWith(
    primary: EduColors.primary,
    onPrimary: Colors.white,
    primaryContainer: EduColors.primarySoft,
    onPrimaryContainer: EduColors.primaryStrong,
    surface: EduColors.surface,
    onSurface: EduColors.text,
    onSurfaceVariant: EduColors.textMuted,
    outline: EduColors.borderStrong,
    outlineVariant: EduColors.border,
    error: EduColors.danger,
  );
  final radius = BorderRadius.circular(EduRadius.md);
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: color, width: width),
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: EduFont.family, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: EduColors.background,
    textTheme: base.textTheme.apply(bodyColor: EduColors.text, displayColor: EduColors.text),
    dividerColor: EduColors.divider,
    appBarTheme: const AppBarTheme(
      backgroundColor: EduColors.surface,
      titleTextStyle: TextStyle(
        fontFamily: EduFont.family,
        fontSize: EduFont.xl,
        fontWeight: EduFont.semibold,
        color: EduColors.text,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: EduColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: EduSpace.lg, vertical: EduSpace.md),
      hintStyle: const TextStyle(color: EduColors.textMuted),
      border: border(EduColors.borderStrong, 1.5),
      enabledBorder: border(EduColors.borderStrong, 1.5),
      focusedBorder: border(EduColors.primary, 2),
      errorBorder: border(EduColors.danger, 1.5),
      focusedErrorBorder: border(EduColors.danger, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(EduSize.controlLarge),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(EduRadius.lg)),
        textStyle: const TextStyle(fontFamily: EduFont.family, fontSize: EduFont.lg, fontWeight: EduFont.semibold),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, EduSize.control),
        foregroundColor: EduColors.text,
        side: const BorderSide(color: EduColors.borderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(EduRadius.md)),
        textStyle: const TextStyle(fontFamily: EduFont.family, fontSize: EduFont.md, fontWeight: EduFont.medium),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, EduSize.control),
        foregroundColor: EduColors.primary,
        textStyle: const TextStyle(fontFamily: EduFont.family, fontSize: EduFont.md, fontWeight: EduFont.medium),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: EduColors.surface,
      indicatorColor: EduColors.primarySoft,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: EduFont.family,
          fontSize: EduFont.xs,
          color: states.contains(WidgetState.selected) ? EduColors.primaryStrong : EduColors.textMuted,
        ),
      ),
    ),
  );
}
