import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/own_opportunity.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/opportunities/opportunities_controllers.dart';
import 'package:we_can/features/discovery/presentation/opportunities/widgets/opportunity_entry.dart';

/// Something the person made or applied for, with the title of its part
/// above the first one.
class OwnOpportunityRow extends StatelessWidget {
  const OwnOpportunityRow({
    required this.row,
    required this.before,
    required this.text,
    required this.onOpen,
    super.key,
  });

  final OwnRow row;

  /// The one above it in the list.
  final OwnRow? before;
  final DiscoveryText text;
  final ValueChanged<HomeDestination> onOpen;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final heading = switch (row.part) {
      OwnPart.applied when before?.part != OwnPart.applied =>
        strings.opportunitiesYouApplied,
      OwnPart.appliedEarlier || OwnPart.madeEarlier
          when !(before?.part.isEarlier ?? false) =>
        strings.opportunitiesEarlier,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (heading != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.medium),
            child: Semantics(
              header: true,
              child: Text(
                heading,
                style: AppTypography.title3.style(
                  AppPanelColors.of(context).secondary,
                ),
              ),
            ),
          ),
        switch (row.entry) {
          final OwnOpportunity own => _own(own),
          final SentApplication sent => _sent(sent),
        },
      ],
    );
  }

  void _openItem(String id) =>
      onOpen(RefDestination(ItemRef(ItemType.opportunity, id)));

  Widget _own(OwnOpportunity own) {
    final strings = text.strings;
    final closesAt = own.closesAt;
    final hasApplicants = own.waiting > 0;
    return OpportunityEntry(
      above: hasApplicants
          ? strings.opportunityWrote(own.waiting)
          : switch (own.status) {
              OpportunityStatus.draft => strings.opportunitiesDraft,
              OpportunityStatus.waitingForCheck => strings.opportunityChecking,
              OpportunityStatus.published => strings.opportunitiesOn,
              OpportunityStatus.closed ||
              OpportunityStatus.expired => strings.opportunityClosedTitle,
            },
      title: own.title,
      below: switch (own.status) {
        OpportunityStatus.published when closesAt != null =>
          strings.opportunityOpenUntil(text.date(closesAt)),
        OpportunityStatus.draft ||
        OpportunityStatus.waitingForCheck => strings.opportunitiesOnlyYou,
        _ => strings.opportunitiesYours,
      },
      isOver: own.status.isOver && !hasApplicants,
      onTap: () => _openItem(own.id),
      action: hasApplicants
          ? PillButton(
              label: strings.opportunitySeeApplied,
              kind: PillKind.quiet,
              onTap: () => onOpen(
                OpportunityPartDestination(own.id, OpportunityPart.applicants),
              ),
            )
          : null,
    );
  }

  Widget _sent(SentApplication sent) {
    final strings = text.strings;
    final id = sent.opportunityId;
    final isWaiting = sent.status == ApplicationStatus.pending;
    return OpportunityEntry(
      above: switch (sent.status) {
        ApplicationStatus.pending => strings.opportunitiesWaiting,
        ApplicationStatus.accepted => strings.opportunityAccepted,
        ApplicationStatus.declined => strings.opportunityNotThisTime,
        ApplicationStatus.withdrawn => strings.opportunitiesTookBack,
      },
      title: sent.title,
      below: isWaiting
          ? strings.opportunitiesWaitingBody
          : strings.opportunitiesYouApplied,
      isOver: !isWaiting && sent.status != ApplicationStatus.accepted,
      onTap: id == null ? null : () => _openItem(id),
    );
  }
}
