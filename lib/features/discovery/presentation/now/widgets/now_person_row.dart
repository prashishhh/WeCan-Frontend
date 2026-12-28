import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';

/// One person in a list of WE CAN NOW: face, name and one line.
class NowPersonRow extends StatelessWidget {
  const NowPersonRow({
    required this.photo,
    required this.title,
    required this.detail,
    required this.onTap,
    super.key,
  });

  final String? photo;
  final String title;
  final String detail;
  final VoidCallback onTap;

  static const _face = 52.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    return Pressable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.smallMedium),
          child: Row(
            spacing: AppSpacing.smallMedium,
            children: [
              Avatar(photo: photo, size: _face),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.headline.style(scheme.onSurface),
                    ),
                    Text(
                      detail,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.subheadline.style(secondary),
                    ),
                  ],
                ),
              ),
              AppIcon(AppIcons.chevronRight, size: 16, color: secondary),
            ],
          ),
        ),
      ),
    );
  }
}
