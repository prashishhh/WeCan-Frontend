part of 'opportunity_page.dart';

enum _OwnChoice { edit, longer, close, delete }

/// The page for its publisher.
extension _OwnOpportunityPage on _OpportunityPageState {
  Widget _own(OpportunityDetails details, DiscoveryText text) {
    final isOpen = ref.watch(currentTimeProvider.select(details.isOpen));
    // The backend may say "published" for a moment after the last day.
    final isOver =
        details.status.isOver ||
        (details.status == OpportunityStatus.published && !isOpen);
    final refusal = details.refusal;
    final applied = LetterButton(
      label: _strings.opportunitySeeApplied,
      isMain: true,
      onTap: () => _openPart(OpportunityPart.applicants),
    );
    final (
      Widget? note,
      List<Widget> buttons,
      List<_OwnChoice> choices,
    ) = switch (details.status) {
      _ when isOver => (
        LetterNews(
          title: _strings.opportunityClosedTitle,
          message: _overLine(details, text),
        ),
        [applied],
        const [],
      ),
      OpportunityStatus.draft when refusal != null => (
        LetterNews(title: _strings.opportunityRefused, message: refusal),
        [
          LetterButton(
            label: _strings.opportunitySendAgain,
            isMain: true,
            isBusy: isBusy,
            onTap: () => _openPart(OpportunityPart.edit),
          ),
        ],
        const [_OwnChoice.delete],
      ),
      OpportunityStatus.draft => (
        LetterTag(_strings.opportunityDraft),
        [
          LetterButton(
            label: _strings.opportunitySendTeam,
            isMain: true,
            isBusy: isBusy,
            onTap: _publish,
          ),
          LetterButton(
            label: _strings.opportunityEdit,
            isBusy: isBusy,
            onTap: () => _openPart(OpportunityPart.edit),
          ),
        ],
        const [_OwnChoice.delete],
      ),
      OpportunityStatus.waitingForCheck => (
        LetterNews(
          title: _strings.opportunityChecking,
          message: _strings.opportunityCheckingBody,
        ),
        [
          LetterButton(
            label: _strings.opportunityClose,
            isBusy: isBusy,
            onTap: () => _close(details),
          ),
        ],
        const [],
      ),
      _ => (
        details.hasWaitingChange
            ? LetterNews(
                title: _strings.opportunityChangeWaits,
                message: _strings.opportunityChangeWaitsBody,
              )
            : refusal != null
            ? LetterNews(
                title: _strings.opportunityChangeRefused,
                message: refusal,
              )
            : null,
        [applied],
        const [_OwnChoice.edit, _OwnChoice.longer, _OwnChoice.close],
      ),
    };
    return _letter(
      details,
      text,
      isOver: isOver,
      note: note,
      buttons: buttons,
      toolbar: LetterToolbar(
        onBack: widget.onClose,
        onMore: choices.isEmpty ? null : () => _openOwnMenu(details, choices),
      ),
    );
  }

  String _overLine(OpportunityDetails details, DiscoveryText text) {
    final until = details.answersUntil;
    return until != null && until.isAfter(ref.watch(currentTimeProvider))
        ? _strings.opportunityYoursClosedBody(text.date(until))
        : _strings.opportunityYoursOver;
  }

  void _openPart(OpportunityPart part) =>
      widget.onOpen(OpportunityPartDestination(widget.id, part));

  Future<void> _openOwnMenu(
    OpportunityDetails details,
    List<_OwnChoice> choices,
  ) async {
    final choice = await showRowsSheet(
      context,
      title: details.item.title,
      rows: [
        for (final choice in choices)
          (
            value: choice,
            label: switch (choice) {
              _OwnChoice.edit => _strings.opportunityEdit,
              _OwnChoice.longer => _strings.opportunityLonger,
              _OwnChoice.close => _strings.opportunityClose,
              _OwnChoice.delete => _strings.opportunityDelete,
            },
            isDanger: choice == _OwnChoice.close || choice == _OwnChoice.delete,
          ),
      ],
    );
    if (!mounted) return;
    switch (choice) {
      case _OwnChoice.edit:
        _openPart(OpportunityPart.edit);
      case _OwnChoice.longer:
        await _keepOpenLonger(details);
      case _OwnChoice.close || _OwnChoice.delete:
        await _close(details);
      case null:
        break;
    }
  }

  /// Sends the draft to the team.
  Future<void> _publish() async {
    AppException? refusal;
    final worked = await run(() async {
      try {
        await _controller.change(
          (_) => ref.read(opportunityPublisherProvider).publish(widget.id),
        );
      } on AppException catch (error) {
        const known = {
          'profile_incomplete',
          'profile_hidden',
          'deadline_passed',
        };
        if (!known.contains(error.code)) rethrow;
        refusal = error;
      }
    });
    if (!worked || !mounted) return;
    final error = refusal;
    if (error == null) {
      unawaited(ref.read(keptOpportunityProvider).forget(widget.id));
      unawaited(AppHaptics.success());
      return;
    }
    final wasAboutProfile = await _explainProfile(
      error,
      missing: _strings.opportunityProfilePublish,
      hidden: _strings.opportunityHiddenPublish,
    );
    if (wasAboutProfile || !mounted) return;
    say(_strings.opportunityDayPassed);
    _openPart(OpportunityPart.edit);
  }

  /// Chooses a later last day. The team does not need to look at that.
  Future<void> _keepOpenLonger(OpportunityDetails details) async {
    final day = await chooseLastDay(
      context,
      now: ref.read(clockProvider)(),
      chosen: details.item.closesAt,
    );
    if (day == null || !mounted) return;
    final worked = await _change(() async {
      final publisher = ref.read(opportunityPublisherProvider);
      final form = await publisher.answers(widget.id);
      await publisher.update(widget.id, form.copyWith(deadline: (value: day)));
    });
    if (!worked || !mounted) return;
    final text = DiscoveryText(context, today: ref.read(todayProvider));
    say(_strings.opportunityLongerDone(text.date(day)));
  }

  /// Closes it for good, or throws a draft away.
  Future<void> _close(OpportunityDetails details) async {
    final isDraft = details.status == OpportunityStatus.draft;
    final wasOn = details.status == OpportunityStatus.published;
    final sure = await showConfirmSheet(
      context,
      title: isDraft
          ? _strings.opportunityDeleteTitle
          : _strings.opportunityCloseTitle,
      message: isDraft
          ? _strings.opportunityDeleteBody
          : wasOn
          ? _strings.opportunityCloseBody
          : _strings.opportunityCloseWaitingBody,
      confirmLabel: isDraft
          ? _strings.opportunityDelete
          : _strings.opportunityClose,
      cancelLabel: wasOn
          ? _strings.opportunityKeepOpen
          : _strings.opportunityKeep,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final publisher = ref.read(opportunityPublisherProvider);
    if (wasOn) {
      await _change(() => publisher.close(widget.id));
      return;
    }
    // Others never saw it, so there is no page to come back to.
    if (!await run(() => publisher.close(widget.id))) return;
    unawaited(ref.read(keptOpportunityProvider).forget(widget.id));
    ref
      ..invalidate(ownOpportunitiesProvider)
      ..invalidate(homeControllerProvider);
    say(isDraft ? _strings.opportunityDeleted : _strings.opportunityIsClosed);
    widget.onClose();
  }
}
