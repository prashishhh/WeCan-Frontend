import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/item_entry.dart';

/// One thing in a whole list with the space after it, and the day above the
/// first plan of each day.
class ListedItem extends StatelessWidget {
  const ListedItem({
    required this.item,
    required this.before,
    required this.text,
    required this.onTap,
    super.key,
  });

  final DiscoveryItem item;

  /// The one above it in the list.
  final DiscoveryItem? before;
  final DiscoveryText text;
  final VoidCallback onTap;

  /// Between two items. White space tells them apart, not a line.
  static const gap = AppSpacing.large;

  @override
  Widget build(BuildContext context) {
    final startsAt = _startOf(item);
    final previous = _startOf(before);
    final beginsDay =
        startsAt != null &&
        (previous == null ||
            NepalTime.dayOf(previous) != NepalTime.dayOf(startsAt));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (beginsDay)
          Padding(
            padding: EdgeInsets.only(
              top: before == null ? 0 : AppSpacing.small,
              bottom: AppSpacing.smallMedium,
            ),
            child: DayTitle(moment: startsAt, text: text),
          ),
        ItemEntry(item: item, text: text, onTap: onTap),
        const SizedBox(height: gap),
      ],
    );
  }

  static DateTime? _startOf(DiscoveryItem? item) => switch (item) {
    Activity(:final startsAt) || Event(:final startsAt) => startsAt,
    _ => null,
  };
}
