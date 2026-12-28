import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/saved_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/home_section_text.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/saved/saved_controller.dart';
import 'package:we_can/features/discovery/presentation/saved/widgets/saved_entry.dart';

/// What the person saved, the last saved first. A bookmark is taken off on
/// the page of the thing itself; only what is gone is removed here, because
/// it has no page any more.
class SavedPage extends ConsumerStatefulWidget {
  const SavedPage({
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends ConsumerState<SavedPage> {
  /// The one kind that is shown. Null shows everything.
  ItemType? _type;

  SavedController get _controller =>
      ref.read(savedItemsProvider(_type).notifier);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final provider = savedItemsProvider(_type);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final list = ref.watch(provider);
    final hasNothing = _type == null && (list.value?.items.isEmpty ?? true);
    return PagedListPage<SavedItem>(
      title: strings.savedTitle,
      // With nothing saved there is nothing to choose from.
      filters: hasNothing
          ? null
          : ChoiceChips<ItemType?>(
              label: strings.listsFilter,
              options: [
                (null, strings.listsAll),
                for (final section in HomeSection.values)
                  if (section != HomeSection.people)
                    (section.type, section.title(strings)),
              ],
              chosen: _type,
              onTap: (type) => setState(() => _type = type),
            ),
      emptyText: _type == null ? strings.savedEmpty : strings.savedNothingFits,
      list: list,
      itemBuilder: (context, item, _) => Padding(
        key: ValueKey(item.ref),
        padding: const EdgeInsets.only(bottom: AppSpacing.large),
        child: item.isAvailable
            ? SavedEntry(
                item: item,
                text: text,
                onTap: () => widget.onOpen(RefDestination(item.ref)),
              )
            : GoneEntry(onRemove: () => _remove(item)),
      ),
      onBack: widget.onBack,
      onRefresh: _refresh,
      onLoadMore: ({again = false}) => _controller.loadMore(again: again),
      onFinishProfile: () => widget.onOpen(const FinishProfileDestination()),
    );
  }

  Future<void> _remove(SavedItem item) async {
    final worked = await _controller.remove(item);
    if (!worked) _say((strings) => strings.homeFailedTitle);
  }

  Future<void> _refresh() async {
    final hadList = ref.read(savedItemsProvider(_type)).hasValue;
    final worked = await _controller.refresh();
    // Without a list the page itself says what went wrong.
    if (!worked && hadList) _say((strings) => strings.refreshFailed);
  }

  void _say(String Function(AppLocalizations strings) message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message(AppLocalizations.of(context)))),
    );
  }
}
