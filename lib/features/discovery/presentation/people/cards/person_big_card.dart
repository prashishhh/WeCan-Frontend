import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/people/people_text.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// One person on navy: what both like in the largest letters, then their
/// photo, and who it is. It fills the room it is given.
class PersonBigCard extends StatelessWidget {
  const PersonBigCard({
    required this.person,
    required this.onOpen,
    required this.onMore,
    super.key,
  });

  final Person person;
  final VoidCallback onOpen;
  final VoidCallback onMore;

  static const _maxScale = 1.3;

  /// Below this height the words share one line, so a face still shows.
  static const _low = 420.0;

  /// A face is mostly in the upper part.
  static const _onFace = Alignment(0, -0.7);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final quiet = colors.onFeatureSecondary;
    final words = person.bigWords(strings);
    final wants = person.wantsBelow(strings);
    return ColoredBox(
      color: colors.feature,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxScale,
        child: LayoutBuilder(
          builder: (context, box) {
            final isLow = box.maxHeight < _low;
            final big = isLow ? AppTypography.poster : AppTypography.day;
            return PageInset(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: isLow ? AppSpacing.smallMedium : AppSpacing.large,
                  ),
                  MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          words.lead,
                          style: AppTypography.title3.style(quiet),
                        ),
                        for (final line
                            in isLow ? [words.lines.join(' ')] : words.lines)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              line,
                              textScaler: TextScaler.noScaling,
                              style: big.style(colors.onFeature),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  Expanded(child: _photo(context, strings)),
                  const SizedBox(height: AppSpacing.smallMedium),
                  _name(strings, colors),
                  if (wants != null && !isLow)
                    Text(
                      wants,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.callout.style(quiet),
                    ),
                  const SizedBox(height: AppSpacing.medium),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _photo(BuildContext context, AppLocalizations strings) => Pressable(
    onTap: onOpen,
    label: strings.meetSeeProfile,
    radius: AppRadius.extraLarge,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      child: PhotoOr(
        source: person.photo?.large,
        builder: (context, photo, onFailed) => photo == null
            ? ColoredBox(
                color: AppPanelColors.of(context).featureTrack,
                child: Center(
                  child: LetterFace(
                    photo: null,
                    name: person.displayName,
                    size: _letter,
                    isOnNavy: true,
                  ),
                ),
              )
            : Photo(
                photo,
                preview: person.photo?.small,
                alignment: _onFace,
                onFailed: onFailed,
              ),
      ),
    ),
  );

  static const _letter = 112.0;

  Widget _name(AppLocalizations strings, AppPanelColors colors) => Row(
    children: [
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: person.nameAndAge(strings),
                style: AppTypography.title2
                    .withWeight(FontWeight.w700)
                    .style(colors.onFeature),
              ),
              TextSpan(
                text: '  ${person.place(strings)}',
                style: AppTypography.callout.style(colors.onFeatureSecondary),
              ),
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      Pressable(
        onTap: onMore,
        label: strings.meetMore(person.displayName),
        radius: AppRadius.pill,
        child: SizedBox.square(
          dimension: AppSpacing.minTapTarget,
          child: Center(child: AppIcon(AppIcons.more, color: colors.onFeature)),
        ),
      ),
    ],
  );
}
