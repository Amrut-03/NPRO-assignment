import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Extra semantic colours that [ColorScheme] does not cover.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.rating,
    required this.brandGradient,
  });

  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color rating;

  /// Used for hero surfaces: auth header, sales summary, profile header.
  final Gradient brandGradient;

  static const light = AppPalette(
    success: Color(0xFF16A34A),
    onSuccess: Colors.white,
    warning: Color(0xFFD97706),
    rating: Color(0xFFFFB020),
    brandGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF3657FF), Color(0xFF7B5CFF)],
    ),
  );

  static const dark = AppPalette(
    success: Color(0xFF4ADE80),
    onSuccess: Colors.white,
    warning: Color(0xFFFBBF24),
    rating: Color(0xFFFFB020),
    brandGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF2A3FBF), Color(0xFF5B3FD9)],
    ),
  );

  /// Falls back to the default palette when a theme without the extension
  /// is used (for example in isolated widget tests).
  static AppPalette of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppPalette>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppPalette copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? rating,
    Gradient? brandGradient,
  }) => AppPalette(
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    warning: warning ?? this.warning,
    rating: rating ?? this.rating,
    brandGradient: brandGradient ?? this.brandGradient,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      rating: Color.lerp(rating, other.rating, t)!,
      brandGradient: Gradient.lerp(brandGradient, other.brandGradient, t)!,
    );
  }
}

/// Spacing and radius tokens shared by every screen.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 28;
}

abstract final class AppTheme {
  static const fontFamily = 'PlusJakartaSans';
  static const _brand = Color(0xFF3657FF);
  static const _accent = Color(0xFFFF5A5F);

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    // Fidelity keeps the brand colour vivid instead of the muted tones the
    // default tonal-spot variant produces. Neutral surfaces are set by hand
    // for a clean, slightly cool background with white cards.
    final scheme =
        ColorScheme.fromSeed(
          seedColor: _brand,
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        ).copyWith(
          primary: isDark ? const Color(0xFF8DA2FF) : _brand,
          onPrimary: isDark ? const Color(0xFF0A1550) : Colors.white,
          primaryContainer: isDark
              ? const Color(0xFF1E2A66)
              : const Color(0xFFE6EBFF),
          onPrimaryContainer: isDark
              ? const Color(0xFFDDE3FF)
              : const Color(0xFF14237A),
          tertiary: isDark ? const Color(0xFFFF8A8E) : _accent,
          onTertiary: Colors.white,
          surface: isDark ? const Color(0xFF0B0F19) : const Color(0xFFF6F7FB),
          onSurface: isDark ? const Color(0xFFE8EBF2) : const Color(0xFF0F172A),
          onSurfaceVariant: isDark
              ? const Color(0xFF98A2B3)
              : const Color(0xFF64748B),
          surfaceContainerLowest: isDark
              ? const Color(0xFF131926)
              : Colors.white,
          surfaceContainerLow: isDark
              ? const Color(0xFF171E2C)
              : const Color(0xFFF1F3F8),
          surfaceContainer: isDark
              ? const Color(0xFF1B2333)
              : const Color(0xFFECEFF5),
          surfaceContainerHigh: isDark
              ? const Color(0xFF212A3B)
              : const Color(0xFFE6E9F0),
          surfaceContainerHighest: isDark
              ? const Color(0xFF283244)
              : const Color(0xFFE0E4EC),
          outline: isDark ? const Color(0xFF3A4558) : const Color(0xFFCBD2DE),
          outlineVariant: isDark
              ? const Color(0xFF242D3D)
              : const Color(0xFFE6E9F0),
        );

    final palette = isDark ? AppPalette.dark : AppPalette.light;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
    );
    final text = _textTheme(base.textTheme, scheme);
    final radiusMd = BorderRadius.circular(AppSpacing.radiusMd);
    final radiusLg = BorderRadius.circular(AppSpacing.radiusLg);

    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radiusMd,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      colorScheme: scheme,
      textTheme: text,
      extensions: [palette],
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
              ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radiusLg,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        hintStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        prefixIconColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 16,
        ),
        border: inputBorder(scheme.outlineVariant),
        enabledBorder: inputBorder(scheme.outlineVariant),
        disabledBorder: inputBorder(scheme.outlineVariant),
        focusedBorder: inputBorder(scheme.primary, 1.6),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, 1.6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: radiusMd),
          textStyle: text.titleSmall?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: radiusMd),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: text.titleSmall?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        labelStyle: text.labelLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: text.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        subtitleTextStyle: text.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        ),
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusXl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: isDark ? scheme.primary : const Color(0xFFAFC0FF),
        shape: RoundedRectangleBorder(borderRadius: radiusMd),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: scheme.tertiary,
        textColor: scheme.onTertiary,
        textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primaryContainer,
        // ignore: deprecated_member_use
        year2023: false,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: scheme.onSurfaceVariant,
        collapsedIconColor: scheme.onSurfaceVariant,
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base, ColorScheme scheme) {
    TextStyle? tight(TextStyle? s, double spacing, FontWeight weight) =>
        s?.copyWith(letterSpacing: spacing, fontWeight: weight);

    return base
        .copyWith(
          displaySmall: tight(base.displaySmall, -1, FontWeight.w800),
          headlineLarge: tight(base.headlineLarge, -0.8, FontWeight.w800),
          headlineMedium: tight(base.headlineMedium, -0.6, FontWeight.w800),
          headlineSmall: tight(base.headlineSmall, -0.4, FontWeight.w700),
          titleLarge: tight(base.titleLarge, -0.3, FontWeight.w700),
          titleMedium: tight(base.titleMedium, -0.1, FontWeight.w700),
          titleSmall: tight(base.titleSmall, 0, FontWeight.w600),
          labelLarge: tight(base.labelLarge, 0, FontWeight.w600),
          labelMedium: tight(base.labelMedium, 0.1, FontWeight.w600),
          labelSmall: tight(base.labelSmall, 0.2, FontWeight.w600),
        )
        .apply(
          fontFamily: fontFamily,
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        );
  }
}
