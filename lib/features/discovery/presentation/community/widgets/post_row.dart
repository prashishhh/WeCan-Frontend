import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// What somebody is called beside something they wrote. Their account may
/// be gone.
String writerName(PlanPerson? person, AppLocalizations strings) =>
    person == null
    ? strings.chatDeletedPerson
    : person.isYou
    ? strings.planHostYou
    : person.name;

/// "Asha 20 minutes ago", on one line or, with large text, on two.
class WriterLine extends StatelessWidget {
  const WriterLine({required this.name, required this.when, super.key});

  final String name;
  final String when;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.small,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        name,
        style: AppTypography.headline
            .withWeight(FontWeight.w700)
            .style(Theme.of(context).colorScheme.onSurface),
      ),
      Text(
        when,
        style: AppTypography.footnote.style(
          AppPanelColors.of(context).secondary,
        ),
      ),
    ],
  );
}

/// One post in the list of a community. The whole row opens it.
class PostRow extends StatelessWidget {
  const PostRow({
    required this.post,
    required this.when,
    required this.onTap,
    super.key,
  });

  final CommunityPost post;
  final String when;
  final VoidCallback onTap;

  static const face = 48.0;

  /// The rest of a long one is on its own page.
  static const _mostLines = 8;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final name = writerName(post.author, strings);
    final text = post.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.large),
      child: Pressable(
        onTap: onTap,
        radius: AppRadius.medium,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.medium,
          children: [
            if (text == null)
              const _NoFace()
            else
              LetterFace(
                photo: post.author?.photo?.small,
                name: name,
                size: face,
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.extraSmall,
                children: [
                  if (text != null) WriterLine(name: name, when: when),
                  Text(
                    text ?? strings.postDeleted,
                    maxLines: _mostLines,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.style(
                      text == null
                          ? AppPanelColors.of(context).secondary
                          : scheme.onSurface,
                    ),
                  ),
                  if (post.replies > 0 || text != null)
                    Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.extraSmall,
                      ),
                      child: Text(
                        strings.postReplies(post.replies),
                        style: AppTypography.subheadline
                            .withWeight(FontWeight.w600)
                            .style(scheme.primary),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoFace extends StatelessWidget {
  const _NoFace();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: PostRow.face,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppPanelColors.of(context).card,
        shape: BoxShape.circle,
      ),
    ),
  );
}

/// Posts that are still loading.
class PostSkeleton extends StatelessWidget {
  const PostSkeleton({super.key});

  static const _rows = 3;

  @override
  Widget build(BuildContext context) => Skeleton(
    label: AppLocalizations.of(context).homeLoading,
    child: Column(
      children: [
        for (var row = 0; row < _rows; row++)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.extraLarge),
            child: Row(
              spacing: AppSpacing.medium,
              children: [
                SkeletonBox(
                  width: PostRow.face,
                  height: PostRow.face,
                  radius: PostRow.face / 2,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.small,
                    children: [
                      SkeletonBox(
                        width: 110,
                        height: 16,
                        radius: AppRadius.small,
                      ),
                      SkeletonBox(height: 14, radius: AppRadius.small),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
