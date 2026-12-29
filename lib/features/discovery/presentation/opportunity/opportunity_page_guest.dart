part of 'opportunity_page.dart';

enum _GuestChoice { profile, save, report }

/// The page for everybody but its publisher.
extension _GuestOpportunity on _OpportunityPageState {
  Widget _guest(OpportunityDetails details, bool? isSaved, DiscoveryText text) {
    final name = details.item.publisher.name;
    final application = details.application;
    final isOpen = ref.watch(currentTimeProvider.select(details.isOpen));
    final others = LetterButton(
      label: _strings.opportunitySeeOthers,
      onTap: widget.onSeeOthers,
    );
    final (Widget? note, List<Widget> buttons) = switch (application?.status) {
      ApplicationStatus.pending => (
        LetterTag(_strings.opportunityApplied),
        [
          LetterTip(_strings.opportunityAppliedNote(name)),
          LetterButton(
            label: _strings.opportunityTakeBack,
            isBusy: isBusy,
            onTap: () => _takeBack(application!, name),
          ),
        ],
      ),
      ApplicationStatus.accepted => (
        LetterTag(_strings.opportunityAccepted),
        [
          if (application!.conversationId case final chat?) ...[
            LetterTip(_strings.opportunityAcceptedNote(name)),
            LetterButton(
              label: _strings.opportunityOpenChat,
              isMain: true,
              onTap: () => widget.onOpen(ChatDestination(chat)),
            ),
          ],
        ],
      ),
      ApplicationStatus.declined => (
        LetterNews(
          title: _strings.opportunityNotThisTime,
          message: _strings.opportunityNotThisTimeBody(name),
        ),
        [others],
      ),
      _ when !isOpen => (
        LetterNews(
          title: _strings.opportunityClosedTitle,
          message: _strings.opportunityClosedBody(name),
        ),
        [others],
      ),
      _ => (
        null,
        [
          WriteBar(
            name: name,
            onTap: isBusy ? null : () => _write(details, isSaved: isSaved),
          ),
        ],
      ),
    };
    return _letter(
      details,
      text,
      isOver: !isOpen,
      note: note,
      buttons: buttons,
      toolbar: LetterToolbar(
        onBack: widget.onClose,
        isSaved: isSaved,
        onSave: toggleSaved,
        onMore: () => _openGuestMenu(details.item, isSaved: isSaved),
      ),
    );
  }

  Future<void> _openGuestMenu(Opportunity item, {bool? isSaved}) async {
    final openProfile = _senderOf(item).onTap;
    final choice = await showRowsSheet(
      context,
      title: item.title,
      rows: [
        if (openProfile != null)
          (
            value: _GuestChoice.profile,
            label: _strings.opportunitySeeProfileOf(item.publisher.name),
            isDanger: false,
          ),
        if (isSaved != null)
          (
            value: _GuestChoice.save,
            label: isSaved ? _strings.itemUnsave : _strings.itemSave,
            isDanger: false,
          ),
        (
          value: _GuestChoice.report,
          label: _strings.reportAction,
          isDanger: false,
        ),
      ],
    );
    if (!mounted) return;
    switch (choice) {
      case _GuestChoice.profile:
        openProfile?.call();
      case _GuestChoice.save:
        await toggleSaved();
      case _GuestChoice.report:
        await report();
      case null:
        break;
    }
  }

  Future<void> _write(OpportunityDetails details, {bool? isSaved}) async {
    final result = await showApplySheet(
      context,
      name: details.item.publisher.name,
      words: _words,
      onSend: (introduction) => _controller.change(
        (_) => ref
            .read(opportunityRepositoryProvider)
            .apply(widget.id, introduction: introduction),
      ),
    );
    if (!mounted) return;
    switch (result) {
      case ApplySent():
        _words.clear();
        unawaited(AppHaptics.success());
      case ApplyRefused(:final error):
        await _explainApply(error, details, isSaved: isSaved);
      case null:
        break;
    }
  }

  Future<void> _explainApply(
    AppException error,
    OpportunityDetails details, {
    required bool? isSaved,
  }) async {
    final name = details.item.publisher.name;
    final wasAboutProfile = await _explainProfile(
      error,
      missing: _strings.opportunityProfileApply(name),
      hidden: _strings.opportunityHiddenApply(name),
    );
    if (wasAboutProfile || !mounted) return;
    if (error.code == 'listing_closed') {
      unawaited(reload());
      final others = await showNewsSheet(
        context,
        title: _strings.opportunityJustClosedTitle,
        message: _strings.opportunityJustClosedBody(name),
        actionLabel: _strings.opportunitySeeOthers,
        closeLabel: _strings.close,
      );
      if (others && mounted) widget.onSeeOthers();
    } else if (error.code == 'already_applied') {
      await showNewsSheet(
        context,
        title: _strings.opportunityNotAgainTitle,
        message: _strings.opportunityNotAgainBody,
        closeLabel: _strings.close,
      );
      if (mounted) await reload();
    } else if (error.failure == AppFailure.rateLimited) {
      await _explainEnough(error.retryAfter, isSaved: isSaved ?? true);
    } else {
      await explain(error);
    }
  }

  Future<void> _explainEnough(
    Duration? retryAfter, {
    required bool isSaved,
  }) async {
    final text = DiscoveryText(context, today: ref.read(todayProvider));
    final save = await showNewsSheet(
      context,
      title: _strings.opportunityEnoughTitle,
      message: retryAfter == null
          ? _strings.opportunityEnoughLater
          : _strings.opportunityEnoughBody(
              opportunityWhen(ref.read(clockProvider)().add(retryAfter), text),
            ),
      actionLabel: isSaved ? null : _strings.opportunitySaveForLater,
      closeLabel: _strings.close,
    );
    if (!save || !mounted) return;
    await toggleSaved();
    if (mounted) say(_strings.opportunitySaved);
  }

  Future<void> _takeBack(OwnApplication application, String name) async {
    final sure = await showNewsSheet(
      context,
      title: _strings.opportunityTakeBackTitle,
      message: _strings.opportunityTakeBackBody(name),
      actionLabel: _strings.opportunityTakeBackYes,
      closeLabel: _strings.opportunityKeep,
    );
    if (!sure || !mounted) return;
    await _change(
      () => ref
          .read(opportunityRepositoryProvider)
          .withdraw(widget.id, applicationId: application.id),
    );
  }
}
