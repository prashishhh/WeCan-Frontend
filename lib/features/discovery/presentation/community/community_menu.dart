import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';

enum CommunityMenuChoice {
  people,
  invite,
  edit,
  about,
  plan,
  save,
  report,
  leave,
  close,
}

/// What the person can do with a community, as the backend allows it.
List<CommunityMenuChoice> communityChoices(CommunityDetails details) {
  final isOpen = details.status == CommunityStatus.active;
  return [
    if (details.isMember) CommunityMenuChoice.people,
    if (details.canManage) ...[
      CommunityMenuChoice.invite,
      CommunityMenuChoice.edit,
    ],
    CommunityMenuChoice.about,
    if (details.isMember && isOpen) CommunityMenuChoice.plan,
    // Nobody saves or reports what is their own.
    if (!details.isOwn) ...[
      CommunityMenuChoice.save,
      CommunityMenuChoice.report,
    ],
    if (details.isMember) CommunityMenuChoice.leave,
    if (details.isOwn && isOpen) CommunityMenuChoice.close,
  ];
}

/// The menu behind the three dots. Null when the person closed it.
Future<CommunityMenuChoice?> showCommunityMenu(
  BuildContext context, {
  required CommunityDetails details,
  required bool? isSaved,
}) => showAppSheet<CommunityMenuChoice>(
  context,
  builder: (context) {
    final strings = AppLocalizations.of(context);
    return SheetBody(
      title: details.item.name,
      children: [
        for (final choice in communityChoices(details))
          if (choice != CommunityMenuChoice.save || isSaved != null)
            SheetRow(
              label: switch (choice) {
                CommunityMenuChoice.people => strings.communityMenuPeople,
                CommunityMenuChoice.invite => strings.communityMenuInvite,
                CommunityMenuChoice.edit => strings.communityMenuEdit,
                CommunityMenuChoice.about => strings.communityMenuAbout,
                CommunityMenuChoice.plan => strings.plansMake,
                CommunityMenuChoice.save =>
                  isSaved ?? false
                      ? strings.communityMenuUnsave
                      : strings.itemSave,
                CommunityMenuChoice.report => strings.reportAction,
                CommunityMenuChoice.leave => strings.communityLeave,
                CommunityMenuChoice.close => strings.communityMenuClose,
              },
              isDanger:
                  choice == CommunityMenuChoice.leave ||
                  choice == CommunityMenuChoice.close,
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

/// Shows the rules of a community. Returns whether the person still wants
/// to join.
Future<bool> confirmJoining(
  BuildContext context, {
  required CommunityDetails details,
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (context) {
        final strings = AppLocalizations.of(context);
        final needsAnswer =
            details.joining == JoiningRule.approval &&
            details.membership != MembershipStatus.invited;
        return SheetBody(
          title: strings.communityBeforeTitle,
          children: [
            if (details.rules.isNotEmpty) ...[
              Text(
                details.rules,
                style: AppTypography.body.style(
                  Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.small),
            ],
            Text(
              strings.communityBeforeNote,
              style: AppTypography.subheadline.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
            const SizedBox(height: AppSpacing.mediumLarge),
            WeCanButton(
              label: needsAnswer ? strings.offerAskToJoin : strings.offerJoin,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: AppSpacing.small),
            WeCanButton(
              label: strings.notNow,
              kind: WeCanButtonKind.tonal,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        );
      },
    ) ??
    false;
