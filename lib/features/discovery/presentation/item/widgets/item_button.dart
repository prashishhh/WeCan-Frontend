import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/item_offer.dart';

/// The button of the page: white while there is something to do, quiet with
/// a tick once it is done, and quiet without one when it is over.
class ItemButton extends StatelessWidget {
  const ItemButton({
    required this.offer,
    required this.isBusy,
    required this.onPressed,
    super.key,
  });

  final ItemOffer offer;
  final bool isBusy;
  final VoidCallback onPressed;

  static const _tick = 18.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: WeCanButton(
      label: offerLabel(offer, AppLocalizations.of(context)),
      kind: offer.isDone || offer.isOver
          ? WeCanButtonKind.onFeatureQuiet
          : WeCanButtonKind.onFeature,
      icon: offer.isDone ? const AppIcon(AppIcons.check, size: _tick) : null,
      loading: isBusy,
      onPressed: offer.isOver || (offer.isDone && !offer.canBeTakenBack)
          ? null
          : onPressed,
    ),
  );
}

String offerLabel(ItemOffer offer, AppLocalizations strings) => switch (offer) {
  ItemOffer.publish => strings.makePlanPublish,
  ItemOffer.join => strings.offerJoin,
  ItemOffer.askToJoin => strings.offerAskToJoin,
  ItemOffer.register => strings.offerRegister,
  ItemOffer.connect => strings.offerConnect,
  ItemOffer.answerRequest => strings.offerAnswerRequest,
  ItemOffer.apply => strings.offerApply,
  ItemOffer.directions => strings.offerDirections,
  ItemOffer.joinedActivity => strings.offerJoinedActivity,
  ItemOffer.joinedCommunity => strings.offerJoinedCommunity,
  ItemOffer.registered => strings.offerRegistered,
  ItemOffer.requestSent => strings.offerRequestSent,
  ItemOffer.applicationSent => strings.offerApplicationSent,
  ItemOffer.connected => strings.offerConnected,
  ItemOffer.applicationAccepted => strings.offerApplicationAccepted,
  ItemOffer.applicationDeclined => strings.offerApplicationDeclined,
  ItemOffer.full => strings.offerFull,
  ItemOffer.started => strings.offerStarted,
  ItemOffer.registrationClosed => strings.offerRegistrationClosed,
  ItemOffer.closed => strings.offerClosed,
  ItemOffer.answerInvitation => strings.plansAccept,
  ItemOffer.notOpen => strings.planCannotJoin,
  ItemOffer.over => strings.offerOver,
  ItemOffer.cancelled => strings.offerCancelled,
};
