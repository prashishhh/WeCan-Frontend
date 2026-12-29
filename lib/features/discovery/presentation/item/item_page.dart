import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/links/map_app_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_offer.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/item/answer_sheet.dart';
import 'package:we_can/features/discovery/presentation/item/apply_sheet.dart';
import 'package:we_can/features/discovery/presentation/item/item_actions.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/item/item_header.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_button.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_content.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_layout.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_problem.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_toolbar.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';
import 'package:we_can/features/discovery/presentation/widgets/small_link.dart';

/// The page of one person, community, place or opportunity: what it is, and
/// the one thing to do with it. Activities and events have `PlanPage`.
class ItemPage extends ConsumerStatefulWidget {
  const ItemPage({
    required this.itemRef,
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    this.preview,
    super.key,
  });

  final ItemRef itemRef;

  /// The card that was tapped. It is shown while the page loads.
  final DiscoveryItem? preview;
  final VoidCallback onClose;

  /// Called when taking part needs a finished profile first.
  final VoidCallback onFinishProfile;

  /// Called when the server no longer accepts the session.
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ItemPage> createState() => _ItemPageState();
}

class _ItemPageState extends ConsumerState<ItemPage>
    with ActionRunner, ItemActions {
  /// Faces sit in the upper part of a portrait.
  static const _onFace = Alignment(0, -0.56);

  ItemRef get _item => widget.itemRef;
  AppLocalizations get _strings => AppLocalizations.of(context);
  ItemController get _controller =>
      ref.read(itemControllerProvider(_item).notifier);

  @override
  ItemRef get itemRef => widget.itemRef;

  @override
  void closePage() => widget.onClose();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() => _controller.reload();

  Future<void> _change(Future<void> Function(ItemRepository) send) =>
      run(() => _controller.change(send));

  Future<void> _press(ItemDetails details, ItemOffer offer) async {
    switch (offer) {
      case ItemOffer.join || ItemOffer.askToJoin:
        await _change((repository) => repository.join(_item));
      case ItemOffer.connect:
        await _change(
          (repository) => repository.sendConnectionRequest(_item.id),
        );
      case ItemOffer.answerRequest:
        await _answer(details);
      case ItemOffer.apply:
        final refusal = await showApplySheet(
          context,
          onSend: (introduction) => _controller.change(
            (repository) =>
                repository.apply(_item.id, introduction: introduction),
          ),
        );
        if (refusal != null && mounted) await explain(refusal);
      case ItemOffer.directions:
        await _openMap(details);
      case ItemOffer.joinedCommunity ||
          ItemOffer.requestSent ||
          ItemOffer.applicationSent:
        await _takeBack(details, offer);
      // Plans have a page of their own.
      case ItemOffer.publish ||
          ItemOffer.register ||
          ItemOffer.answerInvitation ||
          ItemOffer.joinedActivity ||
          ItemOffer.registered ||
          ItemOffer.notOpen ||
          ItemOffer.connected ||
          ItemOffer.applicationAccepted ||
          ItemOffer.applicationDeclined ||
          ItemOffer.full ||
          ItemOffer.started ||
          ItemOffer.registrationClosed ||
          ItemOffer.closed ||
          ItemOffer.over ||
          ItemOffer.cancelled:
        break;
    }
  }

  Future<void> _answer(ItemDetails details) async {
    if (details is! PersonDetails) return;
    final requestId = details.requestId;
    if (requestId == null) return;
    final accept = await showAnswerSheet(
      context,
      name: details.item.displayName,
    );
    if (accept == null || !mounted) return;
    await _change(
      (repository) =>
          repository.answerConnectionRequest(requestId, accept: accept),
    );
  }

  Future<void> _takeBack(ItemDetails details, ItemOffer offer) async {
    final strings = _strings;
    final (title, message, action) = switch (offer) {
      ItemOffer.joinedCommunity => (
        strings.leaveCommunityTitle,
        strings.leaveCommunityBody,
        strings.leaveAction,
      ),
      ItemOffer.applicationSent => (
        strings.withdrawTitle,
        strings.withdrawBody,
        strings.takeBackAction,
      ),
      _ => (
        strings.takeBackTitle,
        strings.takeBackBody,
        strings.takeBackAction,
      ),
    };
    final sure = await showConfirmSheet(
      context,
      title: title,
      message: message,
      confirmLabel: action,
      cancelLabel: strings.notNow,
    );
    if (!sure || !mounted) return;
    await _change(
      (repository) => switch (details) {
        PersonDetails(:final requestId?) => repository.cancelConnectionRequest(
          requestId,
        ),
        OpportunityDetails(:final applicationId?) =>
          repository.withdrawApplication(
            _item.id,
            applicationId: applicationId,
          ),
        _ => repository.leave(_item),
      },
    );
  }

  Future<void> _openMap(ItemDetails details) async {
    if (details is! PlaceDetails) return;
    final opened = await ref
        .read(mapAppOpenerProvider)
        .open(
          latitude: details.latitude,
          longitude: details.longitude,
          name: details.item.name,
        );
    if (!opened && mounted) say(_strings.mapOpenFailed);
  }

  Future<void> _openCredit() async {
    final opened = await ref
        .read(externalLinkOpenerProvider)
        .open(openStreetMapCopyright);
    if (!opened && mounted) say(_strings.linkOpenFailed);
  }

  @override
  Widget build(BuildContext context) {
    final provider = itemControllerProvider(_item);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final state = ref.watch(provider);
    final data = state.value;
    if (data == null && state.hasError && !state.isLoading) {
      final error = state.error;
      return ItemProblem(
        failure: error is AppException ? error.failure : AppFailure.unexpected,
        onRetry: () => ref.invalidate(provider),
        onClose: widget.onClose,
      );
    }
    return Scaffold(body: _page(data));
  }

  /// The picture of [item]. The details bring new links for the picture the
  /// tapped card has shown already. The card's links stay in use while they
  /// work, so the same picture is not downloaded twice.
  PhotoLinks? _photoOf(DiscoveryItem item) {
    final photo = photoOf(item);
    final preview = widget.preview;
    if (photo == null || preview == null) return photo;
    final shown = photoOf(preview);
    final now = ref.read(clockProvider)();
    return shown != null && shown.expiresAt.isAfter(now) ? shown : photo;
  }

  Widget _page(ItemPageData? data) {
    final details = data?.details;
    final item = details?.item ?? widget.preview;
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final offer = details == null
        ? null
        : ref.watch(currentTimeProvider.select(details.offer));
    final links = item == null ? null : _photoOf(item);
    return PhotoOr(
      source: links?.large,
      builder: (context, photo, onFailed) => ItemLayout(
        picture: photo != null
            ? Photo(
                photo,
                preview: links?.small,
                alignment: item is Person ? _onFace : Alignment.center,
                onFailed: onFailed,
              )
            : item is Place
            ? PlacePicture(category: item.category)
            : null,
        toolbar: ItemToolbar(
          type: _item.type,
          // Nobody saves what is their own.
          isSaved: details?.isOwn ?? false ? null : data?.isSaved,
          onSave: toggleSaved,
          onMore: details == null || details.isOwn
              ? null
              : () => openSafetyMenu(details.item),
          onClose: widget.onClose,
        ),
        content: item == null
            ? const SizedBox.shrink()
            // The name moves up to make room for the details, not at once.
            : AnimatedSize(
                duration: AppMotion.reduced(context)
                    ? Duration.zero
                    : AppMotion.normal,
                curve: AppMotion.standard,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  // Only the height may change, or the name would slide.
                  width: double.infinity,
                  child: ItemContent(
                    item: item,
                    details: details,
                    hasPhoto: photo != null,
                    text: text,
                    onOpenLink: openCheckedLink,
                  ),
                ),
              ),
        actions: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.large),
          child: Column(
            children: [
              if (details == null)
                const ItemLoading()
              else if (offer != null)
                ItemButton(
                  offer: offer,
                  isBusy: isBusy,
                  onPressed: () => _press(details, offer),
                ),
              if (details case PlaceDetails(creditsOpenStreetMap: true))
                SmallLink(label: _strings.placesCredit, onTap: _openCredit),
            ],
          ),
        ),
      ),
    );
  }
}
