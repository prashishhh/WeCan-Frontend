import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/theme/app_status_colors.dart';
import 'package:we_can/design_system/tokens/app_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';

/// The app's light and dark themes. Screens read colours and text styles from
/// the theme, so a token change reaches every screen.
abstract final class AppTheme {
  static ThemeData get light =>
      _build(_lightScheme, AppStatusColors.light, AppPanelColors.light);
  static ThemeData get dark =>
      _build(_darkScheme, AppStatusColors.dark, AppPanelColors.dark);

  /// The colour of the phone's clock and battery over the app's page: dark
  /// in light mode, light in dark mode.
  static SystemUiOverlayStyle systemOverlayOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark;

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.navy,
    onPrimary: AppColors.white,
    primaryContainer: AppColors.navyTint,
    onPrimaryContainer: AppColors.deepNavy,
    secondary: AppColors.deepNavy,
    onSecondary: AppColors.white,
    secondaryContainer: AppColors.lightGray,
    onSecondaryContainer: AppColors.ink,
    tertiary: AppColors.navyShade,
    onTertiary: AppColors.white,
    error: AppColors.errorRed,
    onError: AppColors.white,
    errorContainer: Color(0xFFFFE5E7),
    onErrorContainer: Color(0xFF5C0009),
    surface: AppColors.white,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.secondaryGray,
    surfaceContainerLowest: AppColors.white,
    surfaceContainerLow: AppColors.offWhite,
    surfaceContainer: AppColors.paleGray,
    surfaceContainerHigh: AppColors.lightGray,
    surfaceContainerHighest: AppColors.lightGrayStrong,
    outline: AppColors.borderStrong,
    outlineVariant: AppColors.borderSoft,
    shadow: AppColors.black,
    scrim: AppColors.black,
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.white,
    inversePrimary: AppColors.navyOnDark,
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.navyOnDark,
    onPrimary: AppColors.deepNavy,
    primaryContainer: AppColors.navyShade,
    onPrimaryContainer: AppColors.navyTint,
    secondary: AppColors.navyTint,
    onSecondary: AppColors.deepNavy,
    secondaryContainer: AppColors.graphiteHigh,
    onSecondaryContainer: AppColors.paleGray,
    tertiary: AppColors.navyTint,
    onTertiary: AppColors.deepNavy,
    error: AppColors.errorRedOnDark,
    onError: AppColors.black,
    errorContainer: Color(0xFF5C0009),
    onErrorContainer: Color(0xFFFFE5E7),
    surface: AppColors.black,
    onSurface: AppColors.paleGray,
    onSurfaceVariant: AppColors.secondaryGrayOnDark,
    surfaceContainerLowest: AppColors.black,
    surfaceContainerLow: AppColors.graphiteLow,
    surfaceContainer: AppColors.graphite,
    surfaceContainerHigh: AppColors.graphiteHigh,
    surfaceContainerHighest: AppColors.graphiteHighest,
    outline: AppColors.secondaryGray,
    outlineVariant: AppColors.borderOnDark,
    shadow: AppColors.black,
    scrim: AppColors.black,
    inverseSurface: AppColors.paleGray,
    onInverseSurface: AppColors.ink,
    inversePrimary: AppColors.navy,
  );

  static ThemeData _build(
    ColorScheme scheme,
    AppStatusColors status,
    AppPanelColors panel,
  ) {
    final text = AppTypography.textTheme(
      scheme.onSurface,
      scheme.onSurfaceVariant,
    );
    const buttonSize = Size(AppSpacing.minTapTarget, 52);
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.large);
    const pill = StadiumBorder();
    final fieldShape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.medium),
      borderSide: BorderSide(color: scheme.outline),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppTypography.textFamily,
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      // Apple-style feedback: no ripples. WeCanButton shrinks and dims instead.
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      // iPhone-style slide-in screens with swipe-back, on every platform.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const CupertinoPageTransitionsBuilder(),
        },
      ),
      extensions: [status, panel],
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: pill,
          textStyle: text.labelLarge,
          overlayColor: Colors.transparent,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: pill,
          textStyle: text.labelLarge,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          overlayColor: Colors.transparent,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(
            AppSpacing.minTapTarget,
            AppSpacing.minTapTarget,
          ),
          shape: pill,
          textStyle: text.labelLarge,
          overlayColor: Colors.transparent,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        floatingLabelBehavior: FloatingLabelBehavior.never,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.medium,
        ),
        border: fieldShape,
        enabledBorder: fieldShape,
        focusedBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        disabledBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        labelStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        hintStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        helperStyle: text.bodySmall,
        errorStyle: text.bodySmall?.copyWith(color: scheme.error),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainer,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.large),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
      ),
    );
  }
}
