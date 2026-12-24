import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_colors.dart';

/// Status colours that Material's [ColorScheme] has no role for.
/// Errors use [ColorScheme.error].
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({required this.success, required this.onSuccess});

  static const light = AppStatusColors(
    success: AppColors.successGreen,
    onSuccess: AppColors.white,
  );

  static const dark = AppStatusColors(
    success: AppColors.successGreenOnDark,
    onSuccess: AppColors.black,
  );

  final Color success;
  final Color onSuccess;

  static AppStatusColors of(BuildContext context) =>
      Theme.of(context).extension<AppStatusColors>() ?? light;

  @override
  AppStatusColors copyWith({Color? success, Color? onSuccess}) =>
      AppStatusColors(
        success: success ?? this.success,
        onSuccess: onSuccess ?? this.onSuccess,
      );

  @override
  AppStatusColors lerp(AppStatusColors? other, double t) {
    if (other == null) return this;
    return AppStatusColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
    );
  }
}
