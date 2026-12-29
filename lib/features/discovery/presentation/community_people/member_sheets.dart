import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';

enum MemberChoice { profile, role, handOver, report, remove, ban, block }

/// What the person with [role] can do about another [member]. Null when
/// they closed the menu.
Future<MemberChoice?> showMemberMenu(
  BuildContext context, {
  required CommunityMember member,
  required CommunityRole role,
  required bool isOpen,
}) => showAppSheet<MemberChoice>(
  context,
  builder: (context) {
    final strings = AppLocalizations.of(context);
    final person = member.person;
    final isOwner = role == CommunityRole.owner && isOpen;
    final canRemove = isOpen && role.canRemove(member.role);
    return SheetBody(
      title: person.name,
      message: strings.communityRole(member.role.name),
      children: [
        for (final (choice, label) in [
          if (person.username != null)
            (MemberChoice.profile, strings.meetSeeProfile),
          if (isOwner) ...[
            (MemberChoice.role, strings.communityChangeRole),
            (MemberChoice.handOver, strings.communityHandOver),
          ],
          (MemberChoice.report, strings.reportAction),
          if (canRemove) ...[
            (MemberChoice.remove, strings.peopleRemove),
            (MemberChoice.ban, strings.communityBan),
          ],
          (MemberChoice.block, strings.postBlock(person.name)),
        ])
          SheetRow(
            label: label,
            isDanger: choice.index >= MemberChoice.remove.index,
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

/// Asks what [member] may do in the community. Null when nothing changes.
Future<CommunityRole?> chooseRole(
  BuildContext context, {
  required CommunityMember member,
}) async {
  final role = await showAppSheet<CommunityRole>(
    context,
    builder: (context) => _RoleSheet(member: member),
  );
  return role == member.role ? null : role;
}

class _RoleSheet extends StatefulWidget {
  const _RoleSheet({required this.member});

  final CommunityMember member;

  @override
  State<_RoleSheet> createState() => _RoleSheetState();
}

class _RoleSheetState extends State<_RoleSheet> {
  late var _role = widget.member.role;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return SheetBody(
      title: strings.communityRoleTitle(widget.member.person.name),
      children: [
        for (final role in CommunityRole.given)
          _RoleRow(
            role: role,
            isChosen: role == _role,
            onTap: () => setState(() => _role = role),
          ),
        const SizedBox(height: AppSpacing.smallMedium),
        WeCanButton(
          label: strings.save,
          onPressed: () => Navigator.of(context).pop(_role),
        ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.cancel,
          kind: WeCanButtonKind.tonal,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _RoleRow extends StatelessWidget {
  const _RoleRow({
    required this.role,
    required this.isChosen,
    required this.onTap,
  });

  final CommunityRole role;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      selected: isChosen,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.smallMedium),
        child: Row(
          spacing: AppSpacing.medium,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.communityRole(role.name),
                    style: AppTypography.headline.style(scheme.onSurface),
                  ),
                  Text(
                    strings.communityRoleBody(role.name),
                    style: AppTypography.subheadline.style(
                      AppPanelColors.of(context).secondary,
                    ),
                  ),
                ],
              ),
            ),
            // Keeps its room, so the words do not move.
            Opacity(
              opacity: isChosen ? 1 : 0,
              child: AppIcon(AppIcons.check, color: scheme.primary),
            ),
          ],
        ),
      ),
    );
  }
}
