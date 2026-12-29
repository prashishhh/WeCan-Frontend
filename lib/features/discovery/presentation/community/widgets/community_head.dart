import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Navy on a light page and white on a dark one, for the words that lead a
/// page.
Color leadColor(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.dark
      ? theme.colorScheme.onSurface
      : theme.colorScheme.primary;
}

/// The name of a community in the largest letters.
class CommunityName extends StatelessWidget {
  const CommunityName(this.name, {super.key});

  final String name;

  static const _maxScale = 1.4;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxScale,
      child: Text(name, style: AppTypography.display.style(leadColor(context))),
    ),
  );
}

/// A few faces of who is in it and how many there are. Leads to all of
/// them.
class CommunityFaces extends StatelessWidget {
  const CommunityFaces({
    required this.people,
    required this.label,
    required this.onTap,
    super.key,
  });

  /// The first of them. Empty while they load.
  final List<({String name, String? photo})> people;
  final String label;
  final VoidCallback onTap;

  static const _most = 3;
  static const _face = 34.0;
  static const _ring = 2.0;
  static const _step = 23.0;

  @override
  Widget build(BuildContext context) {
    final shown = people.take(_most).toList();
    return Pressable(
      onTap: onTap,
      radius: AppRadius.small,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: Row(
          spacing: AppSpacing.smallMedium,
          children: [
            if (shown.isNotEmpty)
              SizedBox(
                width: _face + (shown.length - 1) * _step,
                height: _face,
                child: Stack(
                  children: [
                    for (final (index, one) in shown.indexed)
                      PositionedDirectional(
                        start: index * _step,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(_ring),
                            child: LetterFace(
                              photo: one.photo,
                              name: one.name,
                              size: _face - _ring * 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: Text(
                label,
                style: AppTypography.callout.style(
                  AppPanelColors.of(context).secondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The next activity or event of a community.
class NextCommunityPlan extends StatelessWidget {
  const NextCommunityPlan({
    required this.when,
    required this.title,
    required this.allLabel,
    required this.onOpen,
    required this.onAll,
    super.key,
  });

  final String when;
  final String title;
  final String allLabel;
  final VoidCallback onOpen;
  final VoidCallback onAll;

  /// With large text the button goes below, so words stay whole.
  static const _largeText = 1.5;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final words = Pressable(
      onTap: onOpen,
      radius: AppRadius.small,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              when,
              style: AppTypography.subheadline
                  .withWeight(FontWeight.w600)
                  .style(scheme.primary),
            ),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.title3
                  .withWeight(FontWeight.w700)
                  .style(scheme.onSurface),
            ),
          ],
        ),
      ),
    );
    final all = PillButton(label: allLabel, kind: PillKind.quiet, onTap: onAll);
    if (MediaQuery.textScalerOf(context).scale(1) >= _largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.small,
        children: [words, all],
      );
    }
    return Row(
      spacing: AppSpacing.smallMedium,
      children: [
        Expanded(child: words),
        all,
      ],
    );
  }
}

/// What the team said about a community that others do not see yet.
class CommunityNote extends StatelessWidget {
  const CommunityNote({required this.title, required this.message, super.key});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppPanelColors.of(context).card,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mediumLarge,
          vertical: AppSpacing.medium,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.extraSmall,
          children: [
            Text(title, style: AppTypography.title3.style(color)),
            Text(message, style: AppTypography.body.style(color)),
          ],
        ),
      ),
    );
  }
}
