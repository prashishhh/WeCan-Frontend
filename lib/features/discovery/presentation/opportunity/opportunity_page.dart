import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_actions.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/make_opportunity_providers.dart';
import 'package:we_can/features/discovery/presentation/opportunities/opportunities_controllers.dart';
import 'package:we_can/features/discovery/presentation/opportunity/apply_sheet.dart';
import 'package:we_can/features/discovery/presentation/opportunity/last_day.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_sheets.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_text.dart';
import 'package:we_can/features/discovery/presentation/opportunity/widgets/letter.dart';
import 'package:we_can/features/discovery/presentation/opportunity/widgets/letter_parts.dart';
import 'package:we_can/features/discovery/presentation/opportunity/widgets/letter_toolbar.dart';

part 'opportunity_page_guest.dart';
part 'opportunity_page_own.dart';

/// The page of one opportunity, as a letter from whoever published it.
///
/// Others write back to apply and find the answer here. Its publisher looks
/// after it from here.
class OpportunityPage extends ConsumerStatefulWidget {
  const OpportunityPage({
    required this.id,
    required this.onOpen,
    required this.onSeeOthers,
    required this.onClose,
    required this.onSessionEnded,
    this.preview,
    super.key,
  });

  final String id;

  /// The card that was tapped. It is shown while the page loads.
  final Opportunity? preview;

  /// Opens a page over this one.
  final ValueChanged<HomeDestination> onOpen;

  /// Leads to the whole list, in the place of this page.
  final VoidCallback onSeeOthers;
  final VoidCallback onClose;

  /// Called when the server no longer accepts the session.
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<OpportunityPage> createState() => _OpportunityPageState();
}

class _OpportunityPageState extends ConsumerState<OpportunityPage>
    with ActionRunner, ItemActions {
  /// What the person writes to apply. It stays while the page is open, also
  /// when their profile has to be finished first.
  final _words = TextEditingController();

  AppLocalizations get _strings => AppLocalizations.of(context);
  ItemController get _controller =>
      ref.read(itemControllerProvider(itemRef).notifier);

  @override
  ItemRef get itemRef => ItemRef(ItemType.opportunity, widget.id);

  @override
  void closePage() => widget.onClose();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishProfileDestination());

  @override
  Future<void> reload() => _controller.reload();

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  /// Sends one change and loads the page again.
  Future<bool> _change(Future<void> Function() send) =>
      run(() => _controller.change((_) => send()));

  /// Explains why nobody may write yet. Returns false for another refusal.
  Future<bool> _explainProfile(
    AppException error, {
    required String missing,
    required String hidden,
  }) async {
    switch (error.code) {
      case 'profile_incomplete':
        final finish = await showProfileNeeded(context, ref, message: missing);
        if (finish && mounted) finishProfile();
        return true;
      case 'profile_hidden':
        final show = await showNewsSheet(
          context,
          title: _strings.opportunityHiddenTitle,
          message: hidden,
          actionLabel: _strings.opportunityHiddenShow,
          closeLabel: _strings.notNow,
        );
        if (show && mounted) finishProfile();
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = itemControllerProvider(itemRef);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final state = ref.watch(provider);
    final data = state.value;
    if (data == null && state.hasError && !state.isLoading) {
      final error = state.error;
      return LetterProblem(
        failure: error is AppException ? error.failure : AppFailure.unexpected,
        onRetry: () => ref.invalidate(provider),
        onSeeOthers: widget.onSeeOthers,
        onBack: widget.onClose,
      );
    }
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    return switch (data?.details) {
      final OpportunityDetails details when details.isOwn => _own(
        details,
        text,
      ),
      final OpportunityDetails details => _guest(details, data!.isSaved, text),
      _ => _loading(text),
    };
  }

  /// What the tapped card said already, until the rest is there.
  Widget _loading(DiscoveryText text) {
    final item = widget.preview;
    if (item == null) return LetterSkeleton(onBack: widget.onClose);
    return Letter(
      toolbar: LetterToolbar(onBack: widget.onClose),
      sender: _senderOf(item),
      category: item.category.name,
      title: item.title,
      facts: _factsOf(
        item,
        closes: item.closesAt == null ? null : text.date(item.closesAt!),
      ),
    );
  }

  List<LetterFact> _factsOf(
    Opportunity item, {
    required String? closes,
    bool isOver = false,
  }) => opportunityFacts(
    arrangement: item.arrangement,
    area: item.area,
    skills: item.skills,
    community: item.community,
    closes: closes,
    isOver: isOver,
    strings: _strings,
  );

  LetterSender _senderOf(Opportunity item) {
    final person = item.publisher;
    return (
      name: person.isYou ? _strings.opportunityYou : person.name,
      photo: person.photo?.small,
      // Without a username there is no profile to open.
      onTap: person.isYou || person.username == null
          ? null
          : () => widget.onOpen(
              RefDestination(ItemRef(ItemType.person, person.userId)),
            ),
    );
  }

  Letter _letter(
    OpportunityDetails details,
    DiscoveryText text, {
    required LetterToolbar toolbar,
    required bool isOver,
    required Widget? note,
    required List<Widget> buttons,
  }) {
    final item = details.item;
    final closesAt = item.closesAt;
    return Letter(
      toolbar: toolbar,
      sender: _senderOf(item),
      category: item.category.name,
      title: item.title,
      isOver: isOver,
      note: note,
      words: details.description,
      facts: _factsOf(
        item,
        isOver: isOver,
        closes: closesAt == null
            ? _strings.opportunityClosesLater
            : isOver
            ? text.pastDay(closesAt)
            : text.date(closesAt),
      ),
      buttons: buttons,
    );
  }
}
