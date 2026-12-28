import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// Something that is mostly words, with what can be done about it below. A
/// face can stand beside them.
class WordsEntry extends StatelessWidget {
  const WordsEntry({
    required this.headline,
    required this.name,
    required this.detail,
    required this.actions,
    this.face,
    this.above,
    this.isAboveStrong = false,
    this.note,
    this.onTap,
    this.onMore,
    super.key,
  });

  final String headline;

  /// Leads the line under the headline.
  final String name;
  final String detail;

  /// Decorative, except for a time under it.
  final Widget? face;
  final List<Widget> actions;

  /// A short line over the headline, such as "Accepted".
  final String? above;
  final bool isAboveStrong;

  /// What the person themselves wrote.
  final String? note;

  /// Opens what the words are about. Null when there is nothing more to see.
  final VoidCallback? onTap;

  /// Report and block. Null where [onTap] leads to them.
  final VoidCallback? onMore;

  static const _headlineLines = 4;
  static const _maxHeadlineScale = 1.4;

  /// With large text the face goes above the words, which then get the
  /// whole width.
  static const _largeText = 1.5;

  @override
  Widget build(BuildContext context) {
    final isStacked = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    final words = _tappable(_words(context));
    final face = this.face;
    final picture = face == null ? null : _tappable(face, isPicture: true);
    final onMore = this.onMore;
    final more = onMore == null
        ? null
        : Pressable(
            onTap: onMore,
            label: AppLocalizations.of(context).nowMoreAbout(name),
            radius: AppRadius.pill,
            child: SizedBox.square(
              dimension: AppSpacing.minTapTarget,
              child: Center(
                child: AppIcon(
                  AppIcons.more,
                  color: AppPanelColors.of(context).secondary,
                ),
              ),
            ),
          );
    final buttons = Wrap(
      spacing: AppSpacing.small,
      runSpacing: AppSpacing.small,
      children: actions,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.extraLarge),
      child: isStacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.smallMedium,
              children: [
                if (picture != null || more != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [?picture, ?more],
                  ),
                words,
                buttons,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.medium,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.smallMedium,
                    children: [words, buttons],
                  ),
                ),
                if (picture != null || more != null)
                  Column(children: [?picture, ?more]),
              ],
            ),
    );
  }

  /// The words are the button; the face only reacts to a finger as well.
  Widget _tappable(Widget child, {bool isPicture = false}) {
    final onTap = this.onTap;
    if (onTap == null) return child;
    return isPicture
        ? GestureDetector(
            onTap: onTap,
            excludeFromSemantics: true,
            child: child,
          )
        : Pressable(onTap: onTap, radius: AppRadius.medium, child: child);
  }

  Widget _words(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    final above = this.above;
    final note = this.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (above != null)
          Text(
            above,
            style: AppTypography.footnote
                .withWeight(FontWeight.w600)
                .style(isAboveStrong ? scheme.primary : secondary),
          ),
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxHeadlineScale,
          child: Text(
            headline,
            maxLines: _headlineLines,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.title1
                .withWeight(FontWeight.w700)
                .style(scheme.onSurface),
          ),
        ),
        const SizedBox(height: AppSpacing.extraSmall),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: name,
                style: AppTypography.subheadline
                    .withWeight(FontWeight.w600)
                    .style(scheme.onSurface),
              ),
              TextSpan(
                text: '  $detail',
                style: AppTypography.subheadline.style(secondary),
              ),
            ],
          ),
        ),
        if (note != null)
          Text(note, style: AppTypography.subheadline.style(scheme.onSurface)),
      ],
    );
  }
}
