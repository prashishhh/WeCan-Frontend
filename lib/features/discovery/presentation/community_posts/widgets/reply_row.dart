import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/community_post.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/post_row.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// One reply under a post. A tap on it opens what can be done with it.
class ReplyRow extends StatelessWidget {
  const ReplyRow({
    required this.reply,
    required this.when,
    this.onTap,
    this.onRetry,
    super.key,
  });

  final CommunityReply reply;

  /// Empty for one that did not arrive.
  final String when;

  /// Null while there is nothing to do with it.
  final VoidCallback? onTap;

  /// Sends it again. Given when it did not arrive.
  final VoidCallback? onRetry;

  static const _face = 38.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    final text = reply.text;
    final onTap = this.onTap;
    final onRetry = this.onRetry;
    final name = writerName(reply.author, strings);
    final row = Row(
      crossAxisAlignment: text == null
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      spacing: AppSpacing.smallMedium,
      children: [
        if (text == null)
          SizedBox.square(
            dimension: _face,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.card,
                shape: BoxShape.circle,
              ),
            ),
          )
        else
          LetterFace(
            photo: reply.author?.photo?.small,
            name: name,
            size: _face,
          ),
        Expanded(
          child: text == null
              ? Text(
                  strings.postReplyDeleted,
                  style: AppTypography.callout.style(colors.secondary),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WriterLine(name: name, when: when),
                    Text(
                      text,
                      style: AppTypography.body.style(scheme.onSurface),
                    ),
                  ],
                ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.mediumLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onTap == null)
            MergeSemantics(child: row)
          else
            Pressable(onTap: onTap, radius: AppRadius.small, child: row),
          if (onRetry != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: _face + AppSpacing.smallMedium,
              ),
              child: Wrap(
                spacing: AppSpacing.medium,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      strings.postNotSent,
                      style: AppTypography.subheadline.style(scheme.error),
                    ),
                  ),
                  Pressable(
                    onTap: onRetry,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpacing.minTapTarget,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          strings.tryAgain,
                          style: AppTypography.subheadline
                              .withWeight(FontWeight.w600)
                              .style(scheme.primary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
