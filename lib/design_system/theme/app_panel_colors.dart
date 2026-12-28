import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_colors.dart';

/// Colours of cards and featured panels, which Material's [ColorScheme] has
/// no roles for.
@immutable
class AppPanelColors extends ThemeExtension<AppPanelColors> {
  const AppPanelColors({
    required this.card,
    required this.sheet,
    required this.secondary,
    required this.tint,
    required this.feature,
    required this.midnight,
    required this.onFeature,
    required this.photoShade,
    required this.badge,
    required this.onBadge,
  });

  static const light = AppPanelColors(
    card: AppColors.cardGray,
    sheet: AppColors.white,
    secondary: AppColors.secondaryGrayOnCard,
    tint: AppColors.softBlue,
    feature: AppColors.navy,
    midnight: AppColors.midnight,
    onFeature: AppColors.white,
    photoShade: AppColors.photoShade,
    badge: AppColors.badgeRed,
    onBadge: AppColors.white,
  );

  static const dark = AppPanelColors(
    card: AppColors.cardGrayOnDark,
    sheet: AppColors.cardGrayOnDark,
    secondary: AppColors.secondaryGrayOnDark,
    tint: AppColors.softBlueOnDark,
    feature: AppColors.navy,
    midnight: AppColors.midnight,
    onFeature: AppColors.white,
    photoShade: AppColors.photoShade,
    badge: AppColors.badgeRed,
    onBadge: AppColors.white,
  );

  /// The quiet fill of cards, search fields and round buttons.
  final Color card;

  /// A sheet over the page. In dark mode it is lighter than the black page,
  /// so its edge can be seen.
  final Color sheet;

  /// Less important words on [card], [tint] or the page.
  final Color secondary;

  /// Stands in for a missing picture, behind an icon in the primary colour.
  final Color tint;

  /// The navy panel, the same in light and dark mode.
  final Color feature;

  /// The page of one thing, under its picture. The same in both modes.
  final Color midnight;

  /// Words on [feature] and [midnight], and on a photo over [photoShade].
  final Color onFeature;

  /// Fades in over the lower part of a photo so words on it stay readable.
  final Color photoShade;

  /// The count on a button.
  final Color badge;
  final Color onBadge;

  /// Less important words on [feature] or a photo.
  Color get onFeatureSecondary => onFeature.withValues(alpha: 0.84);

  /// The circle behind a button on a photo or [feature].
  Color get photoButton => photoShade.withValues(alpha: 0.5);

  /// The unfilled part of a ring on [feature].
  Color get featureTrack => onFeature.withValues(alpha: 0.2);

  static AppPanelColors of(BuildContext context) =>
      Theme.of(context).extension<AppPanelColors>() ?? light;

  @override
  AppPanelColors copyWith({
    Color? card,
    Color? sheet,
    Color? secondary,
    Color? tint,
    Color? feature,
    Color? midnight,
    Color? onFeature,
    Color? photoShade,
    Color? badge,
    Color? onBadge,
  }) => AppPanelColors(
    card: card ?? this.card,
    sheet: sheet ?? this.sheet,
    secondary: secondary ?? this.secondary,
    tint: tint ?? this.tint,
    feature: feature ?? this.feature,
    midnight: midnight ?? this.midnight,
    onFeature: onFeature ?? this.onFeature,
    photoShade: photoShade ?? this.photoShade,
    badge: badge ?? this.badge,
    onBadge: onBadge ?? this.onBadge,
  );

  @override
  AppPanelColors lerp(AppPanelColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPanelColors(
      card: mix(card, other.card),
      sheet: mix(sheet, other.sheet),
      secondary: mix(secondary, other.secondary),
      tint: mix(tint, other.tint),
      feature: mix(feature, other.feature),
      midnight: mix(midnight, other.midnight),
      onFeature: mix(onFeature, other.onFeature),
      photoShade: mix(photoShade, other.photoShade),
      badge: mix(badge, other.badge),
      onBadge: mix(onBadge, other.onBadge),
    );
  }
}
