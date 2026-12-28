import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_days.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/lists/widgets/item_entry.dart';

/// Supplies today's first activities in an area, for when nobody is free.
/// They are an extra: when they cannot be read, the page goes without.
final todaysActivitiesProvider = FutureProvider.autoDispose
    .family<List<DiscoveryItem>, Area?>((ref, area) async {
      try {
        final page = await ref
            .watch(listRepositoryProvider)
            .browse(ItemType.activity, area: area, days: PlanDays.today);
        return page.items.take(3).toList();
      } on AppException {
        return const [];
      }
    });

/// Stands in for the list while nobody is free, with what else is on today.
class NobodyFree extends ConsumerWidget {
  const NobodyFree({
    required this.isFree,
    required this.area,
    required this.text,
    required this.onOpenItem,
    super.key,
  });

  /// Whether the person is free themselves.
  final bool isFree;
  final Area? area;
  final DiscoveryText text;
  final ValueChanged<DiscoveryItem> onOpenItem;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final today = ref.watch(todaysActivitiesProvider(area)).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.medium),
        PageMessage(
          title: strings.nowNobodyTitle,
          message: isFree ? strings.nowNobodyBodyFree : strings.nowNobodyBody,
        ),
        if (today.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.extraLarge),
          Semantics(
            header: true,
            child: Text(
              strings.nowToday,
              style: AppTypography.title2.style(
                Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          for (final item in today)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.large),
              child: ItemEntry(
                item: item,
                text: text,
                onTap: () => onOpenItem(item),
              ),
            ),
        ],
      ],
    );
  }
}
