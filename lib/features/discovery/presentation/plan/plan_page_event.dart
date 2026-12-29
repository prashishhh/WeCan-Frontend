part of 'plan_page.dart';

/// How the page of an event looks for each person and in each state.
extension on _PlanPageState {
  Widget _event(EventDetails details, bool? isSaved) {
    final item = details.item;
    final text = _text();
    final colors = PlanColors.of(context, PlanType.event);
    final hasStarted = ref.watch(
      currentTimeProvider.select((now) => !item.startsAt.isAfter(now)),
    );
    final offer = ref.watch(currentTimeProvider.select(details.offer));
    final isCancelled = offer == ItemOffer.cancelled;
    return PlanLook(
      picture: CoverPicture(
        cover: _coverOf(item.cover),
        category: details.category.name,
      ),
      startsAt: item.startsAt,
      title: item.title,
      text: text,
      tag: _eventTag(details, offer),
      toolbar: _toolbar(
        details,
        isSaved,
        choices: _choices(details, hasStarted),
      ),
      buttons: [_eventButtons(details, offer, colors, hasStarted: hasStarted)],
      children: [
        ?_eventNews(details, offer, colors),
        if (details.role == PlanRole.registered) _latest(colors, text),
        if (!isCancelled) ...[
          if (details.description.trim().isNotEmpty)
            PlanAbout(details.description.trim(), colors: colors),
          PlanFacts(
            eventFacts(details, text),
            colors: colors,
            onOpenLink: openCheckedLink,
          ),
          if (_eventNote(offer) case final note?)
            PlanNote(note, colors: colors),
        ],
      ],
    );
  }

  /// The details bring new links for the picture the tapped card has shown
  /// already. The card's links stay in use while they work, so the same
  /// picture is not downloaded twice.
  PhotoLinks? _coverOf(PhotoLinks? cover) {
    final shown = switch (widget.preview) {
      Event(:final cover) => cover,
      _ => null,
    };
    final now = ref.read(clockProvider)();
    return cover != null && shown != null && shown.expiresAt.isAfter(now)
        ? shown
        : cover;
  }

  List<PlanMenuChoice> _choices(EventDetails details, bool hasStarted) =>
      switch (details.status) {
        PlanStatus.waitingForCheck => const [PlanMenuChoice.cancel],
        PlanStatus.published when hasStarted => const [PlanMenuChoice.updates],
        PlanStatus.published => const [
          PlanMenuChoice.updates,
          PlanMenuChoice.edit,
          PlanMenuChoice.cancel,
        ],
        PlanStatus.draft => const [],
        PlanStatus.completed ||
        PlanStatus.cancelled => const [PlanMenuChoice.updates],
      };

  String? _eventTag(EventDetails details, ItemOffer? offer) => switch (offer) {
    ItemOffer.cancelled => _strings.plansStanding('cancelled'),
    ItemOffer.publish =>
      details.refusal == null
          ? _strings.plansStanding('draft')
          : _strings.planTagOnlyYou,
    ItemOffer.over when details.role?.isIn ?? false => _strings.plansStanding(
      details.isOwn ? 'hosted' : 'joined',
    ),
    ItemOffer.registered => _strings.plansStanding('going'),
    null => _strings.plansStanding(
      details.status == PlanStatus.waitingForCheck ? 'checked' : 'hosting',
    ),
    _ => null,
  };

  /// What the organizer has to know first, or that it was cancelled.
  Widget? _eventNews(
    EventDetails details,
    ItemOffer? offer,
    PlanColors colors,
  ) {
    if (offer == ItemOffer.cancelled) {
      return PlanNote(
        details.isOwn
            ? _strings.planYouCancelled
            : _strings.planCancelledBy('event', details.organizerName),
        colors: colors,
      );
    }
    if (!details.isOwn || offer == ItemOffer.over) return null;
    final refusal = details.refusal;
    if (details.status == PlanStatus.waitingForCheck) {
      return PlanNote(
        _strings.planBeingChecked,
        body: _strings.planBeingCheckedBody,
        colors: colors,
      );
    }
    if (details.hasWaitingChange) {
      return PlanNote(
        _strings.planChangeWaits,
        body: _strings.planChangeWaitsBody,
        colors: colors,
      );
    }
    if (refusal != null) {
      return PlanNote(
        offer == ItemOffer.publish
            ? _strings.planSentBack
            : _strings.planChangeRefused,
        body: refusal,
        colors: colors,
      );
    }
    return offer == ItemOffer.publish
        ? PlanAbout(_strings.plansOnlyYou, colors: colors)
        : null;
  }

  String? _eventNote(ItemOffer? offer) => switch (offer) {
    ItemOffer.registrationClosed => _strings.planRegistrationClosed,
    ItemOffer.started => _strings.planHasStarted,
    ItemOffer.over => _strings.offerOver,
    _ => null,
  };

  /// The newest update. The event is whole without one, so a failure to
  /// load it stays quiet here; the page with all of them says it.
  Widget _latest(PlanColors colors, DiscoveryText text) {
    final updates = ref.watch(eventUpdatesProvider(_plan.id));
    final latest = updates.value?.items.firstOrNull;
    if (latest == null) return const SizedBox.shrink();
    return UpdateCard(
      words: latest.text,
      when: text.since(latest.sentAt, now: ref.watch(currentTimeProvider)),
      colors: colors,
      onOpen: () => _openPart(PlanPart.updates),
    );
  }

  Widget _eventButtons(
    EventDetails details,
    ItemOffer? offer,
    PlanColors colors, {
    required bool hasStarted,
  }) {
    if (details.isOwn) return _organizerButtons(details, offer, colors);
    switch (offer) {
      case ItemOffer.register:
        final text = _text();
        final ends = details.registrationEndsAt;
        return PlanButtons(
          colors: colors,
          isBusy: isBusy,
          main: (label: _strings.offerRegister, onTap: _join),
          // Until the start goes without saying.
          tip: ends.isBefore(details.item.startsAt)
              ? _strings.planRegisterUntil(text.dayAndTime(ends))
              : null,
        );
      case ItemOffer.registered:
        final giveBack = (
          label: _strings.planGiveBackSeat,
          onTap: () => _leave(
            title: _strings.leaveEventTitle,
            message: _strings.leaveEventBody,
            action: _strings.giveBackAction,
          ),
        );
        final link = details.onlineLink;
        return PlanButtons(
          colors: colors,
          isBusy: isBusy,
          isMainQuiet: link == null,
          main: link == null
              ? giveBack
              : (
                  label: _strings.planJoinOnline,
                  onTap: () => openCheckedLink(link),
                ),
          text: link == null ? null : giveBack,
        );
      case ItemOffer.full:
        return PlanButtons(
          colors: colors,
          main: (label: _strings.offerFull, onTap: null),
          tip: _strings.planSaveForLater,
        );
      default:
        // It is closed, started, is over or was cancelled.
        return PlanButtons(
          colors: colors,
          main: _seeOthers(),
          isMainQuiet: true,
        );
    }
  }

  Widget _organizerButtons(
    EventDetails details,
    ItemOffer? offer,
    PlanColors colors,
  ) {
    final cover = (
      label: _strings.planCover,
      onTap: () => _openPart(PlanPart.cover),
    );
    final edit = (
      label: _strings.draftEdit,
      onTap: () => _openPart(PlanPart.edit),
    );
    final delete = (label: _strings.draftDelete, onTap: _deleteDraft);
    // Nobody reads an update before somebody registered.
    final update = details.registered == 0
        ? null
        : (
            label: _strings.planSendUpdate,
            onTap: () => _openPart(PlanPart.newUpdate),
          );
    final people = (
      label: _strings.planPeople,
      onTap: () => _openPart(PlanPart.guests),
    );
    return switch (offer) {
      ItemOffer.publish => PlanButtons(
        colors: colors,
        isBusy: isBusy,
        main: details.refusal == null
            ? (label: _strings.makePlanPublish, onTap: _publish)
            : (label: _strings.planChangeAndSend, onTap: edit.onTap),
        pair: details.refusal == null ? (edit, cover) : null,
        text: delete,
        isTextDanger: true,
      ),
      ItemOffer.cancelled => PlanButtons(
        colors: colors,
        main: update == null
            ? _seeOthers()
            : (
                label: _strings.planSayWhy,
                onTap: () => _openPart(PlanPart.newUpdate),
              ),
        isMainQuiet: true,
      ),
      ItemOffer.over => PlanButtons(
        colors: colors,
        main: update ?? people,
        text: update == null ? null : people,
      ),
      _ when details.status == PlanStatus.waitingForCheck => PlanButtons(
        colors: colors,
        isBusy: isBusy,
        main: cover,
        isMainQuiet: true,
      ),
      _ => PlanButtons(
        colors: colors,
        isBusy: isBusy,
        main: update,
        pair: (people, cover),
      ),
    };
  }
}
