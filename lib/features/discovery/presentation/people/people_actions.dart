import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/people/note_sheet.dart';
import 'package:we_can/features/discovery/presentation/people/people_changes.dart';
import 'package:we_can/features/discovery/presentation/people/people_controllers.dart';
import 'package:we_can/features/discovery/presentation/people/person_menu.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/notice_sheet.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// What the person can do about somebody, the same way on every page of
/// People: ask, answer, take back, chat, end it, report and block.
///
/// Every change goes through here, so all open pages agree afterwards.
mixin PeopleActions<T extends ConsumerStatefulWidget>
    on ActionRunner<T>, PersonSafety<T> {
  void open(HomeDestination destination);

  AppLocalizations get strings => AppLocalizations.of(context);

  @override
  void finishProfile() => open(const FinishProfileDestination());

  @override
  void afterBlock(String userId) => personLeft(ref, userId);

  /// Asks for a note and sends the request. A page whose button says so
  /// itself [showsSent], and nothing covers the way back.
  Future<void> connect(
    String userId,
    String name, {
    bool showsSent = false,
  }) async {
    if (isBusy) return;
    final result = await showNoteSheet(
      context,
      name: name,
      onSend: (introduction) async {
        final requestId = await ref
            .read(connectionRepositoryProvider)
            .send(userId, introduction: introduction);
        if (!mounted) return;
        contactChanged(ref, userId, ContactState.requestSent, requestId);
      },
    );
    if (result == null || !mounted) return;
    final refusal = result.refusal;
    if (refusal == null) {
      unawaited(AppHaptics.success());
      if (!showsSent) say(strings.offerRequestSent);
      return;
    }
    await explainRequest(refusal);
  }

  /// A refusal to ask never says what the other person did.
  Future<void> explainRequest(AppException refusal) async {
    if (refusal.code == 'request_too_soon') {
      await showNoticeSheet(
        context,
        title: strings.meetCannotAsk,
        message: strings.meetCannotAskBody,
      );
    } else if (refusal.failure == AppFailure.rateLimited) {
      await showNoticeSheet(
        context,
        title: strings.meetEnoughToday,
        message: strings.meetEnoughTodayBody,
      );
    } else {
      await explain(refusal);
    }
  }

  /// Accepts the request and shows that the two are connected.
  Future<void> accept({
    required String requestId,
    required String userId,
    required String name,
    required String? photo,
  }) async {
    String? conversationId;
    final accepted = await run(() async {
      conversationId = await ref
          .read(connectionRepositoryProvider)
          .accept(requestId);
    });
    if (!accepted || !mounted) return;
    unawaited(AppHaptics.success());
    contactChanged(ref, userId, ContactState.connected);
    open(
      ConnectedDestination(
        name: name,
        photo: photo,
        conversationId: conversationId!,
      ),
    );
  }

  /// Declines after asking, because it cannot be undone.
  Future<bool> decline({
    required String requestId,
    required String userId,
    required String name,
  }) async {
    final sure = await showConfirmSheet(
      context,
      title: strings.meetSayNoTitle(name),
      message: strings.meetSayNoBody(name),
      confirmLabel: strings.meetNoThanks,
      cancelLabel: strings.meetKeepRequest,
    );
    if (!sure || !mounted) return false;
    final declined = await run(
      () => ref.read(connectionRepositoryProvider).decline(requestId),
    );
    if (declined && mounted) contactChanged(ref, userId, ContactState.none);
    return declined;
  }

  Future<bool> takeBack({
    required String requestId,
    required String userId,
    required String name,
  }) async {
    final sure = await showConfirmSheet(
      context,
      title: strings.meetTakeBackTitle,
      message: strings.meetTakeBackBody(name),
      confirmLabel: strings.meetTakeBack,
      cancelLabel: strings.meetLeaveIt,
    );
    if (!sure || !mounted) return false;
    final taken = await run(
      () => ref.read(connectionRepositoryProvider).cancel(requestId),
    );
    if (taken && mounted) contactChanged(ref, userId, ContactState.none);
    return taken;
  }

  Future<void> openChatWith(String userId) async {
    String? conversationId;
    final found = await run(() async {
      conversationId = (await connectionWith(ref, userId)).conversationId;
    });
    if (found && mounted) open(ChatDestination(conversationId!));
  }

  /// Ends the connection after asking.
  Future<void> removeConnection({
    required String userId,
    required String name,
    String? connectionId,
  }) async {
    final sure = await showConfirmSheet(
      context,
      title: strings.meetRemoveTitle(name),
      message: strings.meetRemoveBody(name),
      confirmLabel: strings.meetRemove,
      cancelLabel: strings.meetKeep,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final removed = await run(() async {
      final id = connectionId ?? (await connectionWith(ref, userId)).id;
      await ref.read(connectionRepositoryProvider).remove(id);
    });
    if (!removed || !mounted) return;
    contactChanged(ref, userId, ContactState.none);
    say(strings.meetRemoved(name));
  }

  /// Does what was chosen in the menu about somebody. [noteOf] is the
  /// request whose note is reported instead of the profile.
  Future<void> openMenu({
    required String userId,
    required String name,
    bool hasProfile = true,
    bool isConnected = false,
    String? connectionId,
    String? noteOf,
  }) async {
    if (isBusy) return;
    final option = await showPersonMenu(
      context,
      name: name,
      hasProfile: hasProfile,
      isConnected: isConnected,
      hasNote: noteOf != null,
    );
    if (!mounted) return;
    final person = ItemRef(ItemType.person, userId);
    switch (option) {
      case PersonOption.profile:
        open(RefDestination(person));
      case PersonOption.remove:
        await removeConnection(
          userId: userId,
          name: name,
          connectionId: connectionId,
        );
      case PersonOption.report:
        await reportPerson(
          (reason) => ref.read(safetyRepositoryProvider).report(person, reason),
        );
      case PersonOption.reportNote:
        await reportPerson(
          (reason) =>
              ref.read(safetyRepositoryProvider).reportRequest(noteOf!, reason),
        );
      case PersonOption.block:
        await blockPerson(name, userId);
      case null:
        break;
    }
  }
}
