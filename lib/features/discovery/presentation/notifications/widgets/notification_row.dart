import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/app_notification.dart';
import 'package:we_can/features/discovery/presentation/notifications/notification_words.dart';
import 'package:we_can/features/discovery/presentation/widgets/face_picture.dart';

/// One notification: who it is from, what happened and when. A dot marks
/// one that was not read yet.
class NotificationRow extends StatelessWidget {
  const NotificationRow({
    required this.notification,
    required this.when,
    required this.onTap,
    super.key,
  });

  final AppNotification notification;

  /// Already in words, such as "10 minutes ago".
  final String when;
  final VoidCallback onTap;

  static const _faceSize = 56.0;
  static const _dotSize = 10.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strings = AppLocalizations.of(context);
    final sentence = notification.sentence(strings);
    final actor = notification.actor;
    final isUnread = !notification.isRead;
    final body = AppTypography.callout.style(scheme.onSurface);
    final spoken = '$sentence $when';
    return Pressable(
      onTap: onTap,
      radius: AppRadius.medium,
      label: isUnread ? strings.notificationUnread(spoken) : spoken,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
        child: Row(
          spacing: AppSpacing.medium,
          children: [
            ClipOval(
              child: SizedBox.square(
                dimension: _faceSize,
                child: actor == null
                    ? const _TeamMark()
                    : FacePicture(photo: actor.photo?.small, name: actor.name),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(children: _emphasised(sentence)),
                    style: body,
                  ),
                  Text(
                    when,
                    style: AppTypography.subheadline.style(
                      AppPanelColors.of(context).secondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isUnread)
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                ),
                child: const SizedBox.square(dimension: _dotSize),
              ),
          ],
        ),
      ),
    );
  }

  /// Makes the person's name stand out, or else the title. The sentence
  /// comes from the translations, so it is found rather than built.
  List<TextSpan> _emphasised(String sentence) {
    final strong = notification.actor?.name ?? notification.subject?.title;
    final start = strong == null ? -1 : sentence.indexOf(strong);
    if (strong == null || start < 0) return [TextSpan(text: sentence)];
    final end = start + strong.length;
    return [
      TextSpan(text: sentence.substring(0, start)),
      TextSpan(
        text: strong,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      TextSpan(text: sentence.substring(end)),
    ];
  }
}

/// Stands for the app where nobody caused a notification.
class _TeamMark extends StatelessWidget {
  const _TeamMark();

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return ColoredBox(
      color: colors.feature,
      child: Center(
        child: Text(
          'W',
          textScaler: TextScaler.noScaling,
          style: AppTypography.title2
              .withWeight(FontWeight.w700)
              .style(colors.onFeature),
        ),
      ),
    );
  }
}
