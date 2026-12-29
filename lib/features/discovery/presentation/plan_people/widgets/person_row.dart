import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Somebody in a list about a plan: their face and name, a small line, and
/// what can be done. Somebody who waits for an answer is larger, with the
/// answers below their name.
class PersonRow extends StatelessWidget {
  const PersonRow({
    required this.name,
    required this.line,
    this.photo,
    this.hasFace = true,
    this.actions = const [],
    this.isLarge = false,
    this.onTap,
    this.onMore,
    super.key,
  });

  final String name;
  final String line;
  final String? photo;

  /// False where only the name may be known.
  final bool hasFace;
  final List<Widget> actions;
  final bool isLarge;

  /// Opens their profile. Null for the person themselves.
  final VoidCallback? onTap;

  /// Report and block.
  final VoidCallback? onMore;

  static const face = 60.0;
  static const _largeFace = 88.0;

  /// With large text the actions go below, so names stay whole.
  static const _largeText = 1.3;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    final onMore = this.onMore;
    final isStacked =
        isLarge || MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: (isLarge ? AppTypography.title2 : AppTypography.title3).style(
            scheme.onSurface,
          ),
        ),
        if (line.isNotEmpty)
          Text(line, style: AppTypography.subheadline.style(secondary)),
      ],
    );
    final buttons = Wrap(
      spacing: AppSpacing.small,
      runSpacing: AppSpacing.small,
      children: actions,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.mediumLarge),
      child: Row(
        spacing: AppSpacing.medium,
        children: [
          if (hasFace)
            // The words lead to the profile as well, for screen readers.
            GestureDetector(
              onTap: onTap,
              excludeFromSemantics: true,
              child: LetterFace(
                photo: photo,
                name: name,
                size: isLarge ? _largeFace : face,
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.small,
              children: [
                if (onTap == null)
                  MergeSemantics(child: words)
                else
                  Pressable(
                    onTap: onTap,
                    radius: AppRadius.small,
                    child: words,
                  ),
                if (isStacked && actions.isNotEmpty) buttons,
              ],
            ),
          ),
          if (!isStacked && actions.isNotEmpty) buttons,
          if (onMore != null)
            Pressable(
              onTap: onMore,
              label: AppLocalizations.of(context).nowMoreAbout(name),
              radius: AppRadius.pill,
              child: SizedBox.square(
                dimension: AppSpacing.minTapTarget,
                child: Center(child: AppIcon(AppIcons.more, color: secondary)),
              ),
            ),
        ],
      ),
    );
  }
}
