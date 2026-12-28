import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/presentation/category_icons.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/item_row.dart';
import 'package:we_can/features/discovery/presentation/widgets/list_row.dart';

/// The person's own communities or applications, at the top of the list,
/// and the title of what follows.
class OwnEntries extends StatelessWidget {
  const OwnEntries({
    required this.type,
    required this.entries,
    required this.cards,
    required this.hasMore,
    required this.onOpen,
    super.key,
  });

  final ItemType type;
  final List<OwnEntry> entries;

  /// The cards loaded so far. An entry has no picture, so it borrows the
  /// one of its card when that is among them.
  final List<DiscoveryItem> cards;

  /// Whether other items follow.
  final bool hasMore;
  final ValueChanged<OwnEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final isCommunity = type == ItemType.community;
    final byId = {for (final card in cards) card.id: card};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(
          isCommunity ? strings.listsYourCommunities : strings.listsApplied,
        ),
        for (final entry in entries)
          ListRow(
            key: ValueKey(entry.ref),
            leading: RowPicture(
              photo: byId[entry.ref.id]?.picture?.small,
              fallback: RowIcon(_icon(byId[entry.ref.id])),
            ),
            title: entry.title,
            detail: strings.listsStanding(entry.standing.name),
            onTap: () => onOpen(entry),
          ),
        if (hasMore)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.large),
            child: _Title(
              isCommunity ? strings.listsMoreCommunities : strings.listsOpenNow,
            ),
          ),
      ],
    );
  }

  AppIcons _icon(DiscoveryItem? card) => switch (card) {
    Community(:final category) => interestCategoryIcon(category),
    Opportunity(:final category) => opportunityCategoryIcon(category),
    _ =>
      type == ItemType.community
          ? AppIcons.communitiesFilled
          : AppIcons.handFilled,
  };
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: AppTypography.title3.style(
        Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );
}
