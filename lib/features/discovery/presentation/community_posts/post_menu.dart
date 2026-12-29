import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/post_row.dart';

enum PostChoice { profile, copy, report, block, delete }

/// What can be done with something written in a community. Null when the
/// person closed the menu.
Future<PostChoice?> showPostMenu(
  BuildContext context, {
  required PlanPerson? author,
  required bool isReply,
  required bool canDelete,
}) => showAppSheet<PostChoice>(
  context,
  builder: (context) {
    final strings = AppLocalizations.of(context);
    final isOwn = author?.isYou ?? false;
    final other = isOwn ? null : author;
    return SheetBody(
      title: !isOwn
          ? writerName(author, strings)
          : isReply
          ? strings.postOwnReply
          : strings.postOwn,
      children: [
        for (final (choice, label) in [
          if (other?.username != null)
            (PostChoice.profile, strings.meetSeeProfile),
          (PostChoice.copy, strings.postCopy),
          if (!isOwn) (PostChoice.report, strings.reportAction),
          if (other != null) (PostChoice.block, strings.postBlock(other.name)),
          if (canDelete)
            (
              PostChoice.delete,
              isOwn
                  ? strings.postDelete
                  : isReply
                  ? strings.postDeleteOtherReply
                  : strings.postDeleteOther,
            ),
        ])
          SheetRow(
            label: label,
            isDanger: choice == PostChoice.block || choice == PostChoice.delete,
            onTap: () => Navigator.of(context).pop(choice),
          ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.cancel,
          kind: WeCanButtonKind.tonal,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  },
);
