import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/sheet_page.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/person_profile.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/people/people_actions.dart';
import 'package:we_can/features/discovery/presentation/people/people_controllers.dart';
import 'package:we_can/features/discovery/presentation/people/person/person_photos_page.dart';
import 'package:we_can/features/discovery/presentation/people/person/person_sheet.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/people_problem.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_photos_top.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// The page of one person, which looks like the person's own profile. The
/// buttons follow how the two stand with each other.
///
/// Somebody who is hidden, blocked or gone gets one and the same answer.
class PersonPage extends ConsumerStatefulWidget {
  const PersonPage({
    required this.userId,
    required this.onOpen,
    required this.onClose,
    required this.onSessionEnded,
    this.preview,
    super.key,
  });

  final String userId;

  /// The card that was tapped. It shows until the rest has loaded.
  final Person? preview;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onClose;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PersonPage> createState() => _PersonPageState();
}

class _PersonPageState extends ConsumerState<PersonPage>
    with ActionRunner, PersonSafety, PeopleActions {
  final _photos = PageController();

  /// How much of the page the photo takes, and how much of that lies behind
  /// the sheet.
  static const _photoShare = 0.5;
  static const _covered = 44.0;

  static const _shortScreen = 700.0;
  static const _largeText = 1.3;

  @override
  void dispose() {
    _photos.dispose();
    super.dispose();
  }

  @override
  void open(HomeDestination destination) => widget.onOpen(destination);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<void> reload() async => ref.invalidate(personProvider(widget.userId));

  @override
  void afterBlock(String userId) {
    super.afterBlock(userId);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = personProvider(widget.userId);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final state = ref.watch(provider);
    final profile = state.value;
    // An old answer must not hide that the person is gone.
    final hasFailed = state.hasError && !state.isLoading;
    if (hasFailed && (profile == null || _isGone(state.error))) {
      return _withoutPerson(state.error);
    }
    return profile == null ? _loading() : _page(profile);
  }

  static bool _isGone(Object? error) =>
      error is AppException && error.failure == AppFailure.notFound;

  double get _photoHeight =>
      (MediaQuery.sizeOf(context).height * _photoShare).roundToDouble();

  double get _window =>
      _photoHeight -
      MediaQuery.paddingOf(context).top -
      PlanToolbar.height -
      _covered;

  Widget _page(PersonProfile profile) {
    final person = profile.person;
    final name = person.displayName;
    final links = [for (final photo in profile.photos) photo.links];
    return SheetPage(
      toolbar: PlanToolbar(
        onClose: widget.onClose,
        onMore: isBusy ? null : () => _openMenu(person),
        moreLabel: strings.meetMore(name),
      ),
      toolbarHeight: PlanToolbar.height,
      background: links.isEmpty
          ? null
          : ProfilePhotos(photos: links, controller: _photos),
      backgroundHeight: _photoHeight,
      top: PhotoWindow(
        height: _window,
        count: links.length,
        controller: _photos,
        label: strings.meetPhotos(name),
        onTap: links.isEmpty ? null : () => _openPhotos(profile),
      ),
      buttons: _buttons(profile),
      child: PersonSheet(profile: profile),
    );
  }

  void _openMenu(Person person) => unawaited(
    openMenu(
      userId: person.id,
      name: person.displayName,
      hasProfile: false,
      isConnected: person.contact == ContactState.connected,
      connectionId: person.contactId,
    ),
  );

  void _openPhotos(PersonProfile profile) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => PersonPhotosPage(
        name: profile.person.displayName,
        photos: profile.photos,
        first: _photos.hasClients ? (_photos.page ?? 0).round() : 0,
        onSessionEnded: widget.onSessionEnded,
      ),
    ),
  );

  List<Widget> _buttons(PersonProfile profile) {
    final person = profile.person;
    final name = person.displayName;
    final contactId = person.contactId;
    VoidCallback? ready(VoidCallback action) => isBusy ? null : action;
    return switch (person.contact) {
      ContactState.none => [
        WeCanButton(
          label: strings.offerConnect,
          onPressed: ready(() => connect(person.id, name, showsSent: true)),
        ),
      ],
      ContactState.requestSent => [
        WeCanButton(
          label: strings.offerRequestSent,
          kind: WeCanButtonKind.tonal,
          onPressed: null,
        ),
        if (contactId != null)
          WeCanButton(
            label: strings.takeBackAction,
            kind: WeCanButtonKind.text,
            onPressed: ready(
              () =>
                  takeBack(requestId: contactId, userId: person.id, name: name),
            ),
          ),
      ],
      ContactState.requestReceived => [
        ..._answers(person),
        Text(
          strings.meetNoTold(name),
          textAlign: TextAlign.center,
          style: AppTypography.footnote.style(
            AppPanelColors.of(context).secondary,
          ),
        ),
      ],
      ContactState.connected => [
        WeCanButton(
          label: strings.nowOpenChat,
          loading: isBusy,
          onPressed: () => openChatWith(person.id),
        ),
      ],
    };
  }

  /// Accept and No thanks. On a short screen they stand side by side, so
  /// what the other person wrote shows above them.
  List<Widget> _answers(Person person) {
    final requestId = person.contactId;
    final accepting = WeCanButton(
      label: strings.answerAccept,
      loading: isBusy,
      onPressed: requestId == null
          ? null
          : () => accept(
              requestId: requestId,
              userId: person.id,
              name: person.displayName,
              photo: person.photo?.large,
            ),
    );
    final declining = WeCanButton(
      label: strings.meetNoThanks,
      kind: WeCanButtonKind.tonal,
      onPressed: requestId == null || isBusy
          ? null
          : () => decline(
              requestId: requestId,
              userId: person.id,
              name: person.displayName,
            ),
    );
    final media = MediaQuery.of(context);
    final isShort =
        media.size.height < _shortScreen &&
        media.textScaler.scale(1) < _largeText;
    return isShort
        ? [
            Row(
              spacing: AppSpacing.small,
              children: [
                Expanded(child: accepting),
                Expanded(child: declining),
              ],
            ),
          ]
        : [accepting, declining];
  }

  /// The photo of the card, and places for the words.
  Widget _loading() {
    final photo = widget.preview?.photo;
    return SheetPage(
      toolbar: PlanToolbar(onClose: widget.onClose),
      toolbarHeight: PlanToolbar.height,
      background: photo == null
          ? null
          : ProfilePhotos(photos: [photo], controller: _photos),
      backgroundHeight: _photoHeight,
      top: SizedBox(height: _window),
      child: PageInset(
        child: Skeleton(
          label: strings.homeLoading,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.smallMedium,
            children: [
              SkeletonBox(width: 190, height: 52, radius: AppRadius.medium),
              SkeletonBox(width: 150, height: 24, radius: AppRadius.small),
              SkeletonBox(height: 16, radius: AppRadius.small),
              SkeletonBox(width: 250, height: 16, radius: AppRadius.small),
            ],
          ),
        ),
      ),
    );
  }

  Widget _withoutPerson(Object? error) => AskPage(
    onBack: widget.onClose,
    children: [
      PageInset(
        child: _isGone(error)
            ? PeopleMessage(
                title: strings.meetNotThere,
                message: strings.meetNotThereBody,
                actionLabel: strings.meetBackToPeople,
                onAction: widget.onClose,
              )
            : PeopleProblem(
                error: error,
                offline: strings.meetOfflinePeople,
                onRetry: reload,
                onFinishProfile: finishProfile,
              ),
      ),
    ],
  );
}
