part of 'plan_page.dart';

/// How the page of an activity looks for each person and in each state.
extension on _PlanPageState {
  Widget _activity(ActivityDetails details, bool? isSaved) {
    final item = details.item;
    final text = _text();
    final colors = PlanColors.of(context, PlanType.activity);
    final hasStarted = ref.watch(
      currentTimeProvider.select((now) => !item.startsAt.isAfter(now)),
    );
    final offer = ref.watch(currentTimeProvider.select(details.offer));
    final canChange =
        details.isOwn && details.status == PlanStatus.published && !hasStarted;
    return PlanLook(
      picture: HostPicture(name: item.hostName, photo: item.hostPhoto?.small),
      startsAt: item.startsAt,
      title: item.title,
      text: text,
      tag: _activityTag(details, offer),
      toolbar: _toolbar(
        details,
        isSaved,
        choices: [
          if (canChange) ...[
            PlanMenuChoice.people,
            PlanMenuChoice.edit,
            PlanMenuChoice.cancel,
          ],
        ],
      ),
      buttons: [
        _activityButtons(details, offer, colors, hasStarted: hasStarted),
      ],
      children: [
        if (offer == ItemOffer.cancelled)
          _cancelledActivity(details, colors, text)
        else ...[
          if (offer == ItemOffer.publish)
            PlanAbout(_strings.plansOnlyYou, colors: colors)
          else if (details.description.trim().isNotEmpty)
            PlanAbout(details.description.trim(), colors: colors),
          if (details.showsPeople && offer != ItemOffer.publish)
            _faces(details),
          PlanFacts(
            activityFacts(details, text),
            colors: colors,
            onOpenLink: openCheckedLink,
          ),
          if (_activityNote(offer) case final note?)
            PlanNote(note, colors: colors),
        ],
      ],
    );
  }

  String? _activityTag(ActivityDetails details, ItemOffer? offer) =>
      switch (offer) {
        ItemOffer.cancelled => _strings.plansStanding('cancelled'),
        ItemOffer.publish => _strings.plansStanding('draft'),
        ItemOffer.over when details.role?.isIn ?? false =>
          _strings.plansStanding(details.isOwn ? 'hosted' : 'joined'),
        ItemOffer.joinedActivity => _strings.plansStanding('going'),
        ItemOffer.requestSent => _strings.plansStanding('requested'),
        ItemOffer.answerInvitation => _strings.plansInvitesYou(
          details.item.hostName,
        ),
        null => _strings.plansStanding('hosting'),
        _ => null,
      };

  /// Why there is nothing to join. The backend gives no reason, so neither
  /// does the app.
  String? _activityNote(ItemOffer? offer) => switch (offer) {
    ItemOffer.notOpen => _strings.planCannotJoin,
    ItemOffer.started => _strings.planHasStarted,
    ItemOffer.over => _strings.offerOver,
    _ => null,
  };

  Widget _cancelledActivity(
    ActivityDetails details,
    PlanColors colors,
    DiscoveryText text,
  ) {
    final chat = details.conversationId;
    final end = chat == null ? null : ref.watch(_chatEndProvider(chat)).value;
    return PlanNote(
      details.isOwn
          ? _strings.planYouCancelled
          : _strings.planCancelledBy('activity', details.item.hostName),
      body: end == null ? null : _strings.planChatStaysOpen(text.date(end)),
      colors: colors,
    );
  }

  /// Who is going. Only the host and the members get to see that.
  Widget _faces(ActivityDetails details) {
    final members = ref.watch(
      planMembersProvider((
        activityId: _plan.id,
        status: MemberStatus.accepted,
      )),
    );
    final people = members.value?.items ?? const <PlanMember>[];
    // The faces are an extra: the page is whole without them.
    if (people.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.medium),
      child: Pressable(
        label: _strings.planFaces(details.item.going),
        radius: AppRadius.pill,
        onTap: () => _openPart(PlanPart.going),
        child: MemberFaces(
          people: [
            for (final member in people)
              (name: member.person.name, photo: member.person.photo?.small),
          ],
        ),
      ),
    );
  }

  Widget _activityButtons(
    ActivityDetails details,
    ItemOffer? offer,
    PlanColors colors, {
    required bool hasStarted,
  }) {
    final hostName = details.item.hostName;
    final chat = switch (details.conversationId) {
      final id? => (
        label: _strings.planOpenGroupChat,
        onTap: () => widget.onOpen(ChatDestination(id)),
      ),
      null => null,
    };
    final people = (
      label: _strings.planPeople,
      onTap: () => _openPart(PlanPart.going),
    );
    switch (offer) {
      case ItemOffer.publish:
        return PlanButtons(
          colors: colors,
          isBusy: isBusy,
          main: (label: _strings.makePlanPublish, onTap: _publish),
          pair: (
            (label: _strings.draftEdit, onTap: () => _openPart(PlanPart.edit)),
            (label: _strings.draftDelete, onTap: _deleteDraft),
          ),
        );
      case null:
        if (hasStarted || chat == null) {
          return PlanButtons(
            colors: colors,
            main: chat ?? people,
            text: chat == null ? null : people,
          );
        }
        final groupChat = (label: _strings.planGroupChat, onTap: chat.onTap);
        final invite = (
          label: _strings.planInvite,
          onTap: () => _openPart(PlanPart.invite),
        );
        return PlanButtons(
          colors: colors,
          isBusy: isBusy,
          main: details.waiting > 0
              ? (
                  label: _strings.planSeeRequests(details.waiting),
                  onTap: () => _openPart(PlanPart.requests),
                )
              : invite,
          pair: (groupChat, details.waiting > 0 ? invite : people),
        );
      case ItemOffer.join || ItemOffer.askToJoin:
        final asks = offer == ItemOffer.askToJoin;
        return PlanButtons(
          colors: colors,
          isBusy: isBusy,
          main: (
            label: asks ? _strings.offerAskToJoin : _strings.offerJoin,
            onTap: _join,
          ),
          tip: asks ? _strings.planHostSaysYes(hostName) : null,
        );
      case ItemOffer.answerInvitation:
        return PlanButtons(
          colors: colors,
          isBusy: isBusy,
          main: (label: _strings.plansAccept, onTap: _join),
          text: (label: _strings.plansNoThanks, onTap: _refuse),
        );
      case ItemOffer.requestSent:
        return PlanButtons(
          colors: colors,
          isBusy: isBusy,
          isMainQuiet: true,
          main: (
            label: _strings.planTakeBackRequest,
            onTap: () => _leave(
              title: _strings.takeBackTitle,
              message: _strings.takeBackBody,
              action: _strings.takeBackAction,
            ),
          ),
          tip: _strings.planToldWhenYes(hostName),
        );
      case ItemOffer.joinedActivity:
        final leave = (
          label: _strings.leaveAction,
          onTap: () => _leave(
            title: _strings.leaveActivityTitle,
            message: _strings.leaveActivityBody,
            action: _strings.leaveAction,
          ),
        );
        return PlanButtons(
          colors: colors,
          isBusy: isBusy,
          isMainQuiet: chat == null,
          main: chat ?? leave,
          text: chat == null ? null : leave,
        );
      case ItemOffer.full:
        return PlanButtons(
          colors: colors,
          main: (label: _strings.offerFull, onTap: null),
          tip: _strings.planSaveForLater,
        );
      default:
        // It started, is over, was cancelled or is not for them.
        return PlanButtons(
          colors: colors,
          main: chat ?? _seeOthers(),
          isMainQuiet: chat == null,
          text: chat == null || details.isOwn ? null : _seeOthers(),
        );
    }
  }
}
