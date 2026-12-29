import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/feature_words.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/sheet_page.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';
import 'package:we_can/features/discovery/presentation/profile/choose_photo.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_frame.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_photos_top.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_sheet.dart';

/// The person's own profile, as others see it or will see it, with the one
/// step that comes next.
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({
    required this.onOpen,
    required this.onUsePhoto,
    required this.onSignOut,
    required this.onBack,
    required this.onSessionEnded,
    this.photoWasApproved = false,
    super.key,
  });

  final ValueChanged<ProfilePart> onOpen;
  final UsePhoto onUsePhoto;

  /// Signs out and leaves the page.
  final Future<void> Function() onSignOut;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  /// Whether the news that the photo was approved led here. The page then
  /// asks first whether others may see the profile.
  final bool photoWasApproved;

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

enum _Choice { photos, names, hide, signOut }

class _ProfilePageState extends ConsumerState<ProfilePage> with ActionRunner {
  final _photos = PageController();
  late final AppLifecycleListener _lifecycle;
  late var _isReady = widget.photoWasApproved;

  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void initState() {
    super.initState();
    // The team may have looked at the photo meanwhile.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(profileControllerProvider),
    );
    if (widget.photoWasApproved) {
      // A page below may still hold the profile from before the news.
      unawaited(
        Future.microtask(() {
          if (mounted) ref.invalidate(profileControllerProvider);
        }),
      );
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _photos.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishPart());

  @override
  Future<void> reload() =>
      ref.read(profileControllerProvider.notifier).reload();

  Future<void> _openMenu(ProfileData data) async {
    final strings = _strings;
    final choice = await showAppSheet<_Choice>(
      context,
      builder: (context) => SheetBody(
        title: strings.homeProfile,
        children: [
          for (final (choice, label) in [
            (_Choice.photos, strings.profilePhotos),
            (_Choice.names, strings.profileNames),
            if (data.profile.isVisible) (_Choice.hide, strings.profileHide),
            (_Choice.signOut, strings.signOut),
          ])
            SheetRow(
              label: label,
              onTap: () => Navigator.of(context).pop(choice),
            ),
        ],
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case _Choice.photos:
        widget.onOpen(const PhotosPart());
      case _Choice.names:
        widget.onOpen(const NamesPart());
      case _Choice.hide:
        await _hide();
      case _Choice.signOut:
        await _signOut();
      case null:
        break;
    }
  }

  Future<void> _hide() async {
    final strings = _strings;
    final sure = await showConfirmSheet(
      context,
      title: strings.profileHideTitle,
      message: strings.profileHideBody,
      confirmLabel: strings.profileHide,
      cancelLabel: strings.profileKeepVisible,
    );
    if (!sure || !mounted) return;
    if (await run(() => ref.read(profileControllerProvider.notifier).hide())) {
      say(strings.profileNowHidden);
    }
  }

  Future<void> _signOut() async {
    final strings = _strings;
    final sure = await showConfirmSheet(
      context,
      title: strings.profileSignOutTitle,
      message: strings.profileSignOutBody,
      confirmLabel: strings.signOut,
      cancelLabel: strings.profileStaySignedIn,
    );
    if (sure && mounted) await run(widget.onSignOut);
  }

  Future<void> _choosePhoto() => choosePhoto(
    ref,
    use: widget.onUsePhoto,
    onUnreadable: () => say(_strings.coverNotReadable),
  );

  @override
  Widget build(BuildContext context) => ProfileFrame(
    onBack: widget.onBack,
    onSessionEnded: widget.onSessionEnded,
    builder: _page,
  );

  Widget _page(BuildContext context, ProfileData data) {
    final strings = _strings;
    final standing = data.standing;
    if (standing == ProfileStanding.hidden && _isReady) return _ready(data);
    final steps = '${data.open.length}';
    return switch (standing) {
      ProfileStanding.visible => _onPhoto(
        data,
        buttons: [_edit(isMain: true), _Line(strings.profileVisible)],
      ),
      ProfileStanding.hidden => _onPhoto(
        data,
        buttons: [
          _button(strings.profileShow, () => widget.onOpen(const ShowPart())),
          _edit(),
          _Line(strings.profileOnlyYou),
        ],
      ),
      ProfileStanding.checking => _onPhoto(
        data,
        buttons: [_edit(isMain: true), _Line(strings.profileOnlyYou)],
      ),
      ProfileStanding.photoRefused => _onNavy(
        data,
        words: FeatureWords(
          first: strings.profileTryAnother,
          second: strings.profilePhotoWord,
          message: strings.profileRefused(data.refusal!.name),
        ),
        buttons: [
          _button(strings.coverChoose, _choosePhoto),
          _edit(),
          _Line(strings.profileOnceChecked),
        ],
      ),
      ProfileStanding.needsPhoto => _onNavy(
        data,
        words: FeatureWords(
          first: strings.profileAddYour,
          second: strings.profilePhotoWord,
          message: strings.profileMeeting,
        ),
        buttons: [
          _button(strings.profileFinishYours, finishProfile),
          _Line(strings.profileStepsOnlyYou(steps)),
        ],
      ),
      ProfileStanding.halfWay => _onNavy(
        data,
        words: FeatureWords(
          first: strings.profileStepsWord(steps),
          second: strings.profileLeft,
          message: strings.profileAnswersSaved,
        ),
        buttons: [
          _button(strings.profileGoOn, finishProfile),
          _Line(strings.profileOnlyYou),
        ],
      ),
    };
  }

  Widget _button(String label, VoidCallback onPressed) =>
      WeCanButton(label: label, onPressed: isBusy ? null : onPressed);

  Widget _edit({bool isMain = false}) => WeCanButton(
    label: _strings.profileEdit,
    kind: isMain ? WeCanButtonKind.primary : WeCanButtonKind.tonal,
    onPressed: isBusy ? null : () => widget.onOpen(const EditPart()),
  );

  Widget _toolbar(ProfileData data) => PlanToolbar(
    onClose: widget.onBack,
    onMore: isBusy ? null : () => _openMenu(data),
    moreLabel: _strings.profileMenu,
  );

  Widget _onNavy(
    ProfileData data, {
    required FeatureWords words,
    required List<Widget> buttons,
  }) => SheetPage(
    toolbar: _toolbar(data),
    toolbarHeight: PlanToolbar.height,
    top: words,
    buttons: buttons,
    child: ProfileSheet(data: data, isLead: false, onOpen: widget.onOpen),
  );

  /// How much of the page the photo takes, and how much of that lies behind
  /// the sheet.
  static const _photoShare = 0.5;
  static const _covered = 44.0;

  Widget _onPhoto(
    ProfileData data, {
    required List<Widget> buttons,
    Widget? sheet,
  }) {
    final height = (MediaQuery.sizeOf(context).height * _photoShare)
        .roundToDouble();
    final top = MediaQuery.paddingOf(context).top + PlanToolbar.height;
    final photos = [for (final photo in data.shown) photo.links];
    return SheetPage(
      toolbar: _toolbar(data),
      toolbarHeight: PlanToolbar.height,
      background: ProfilePhotos(photos: photos, controller: _photos),
      backgroundHeight: height,
      top: PhotoWindow(
        height: height - top - _covered,
        count: photos.length,
        controller: _photos,
      ),
      buttons: buttons,
      child: sheet ?? ProfileSheet(data: data, onOpen: widget.onOpen),
    );
  }

  Widget _ready(ProfileData data) {
    final strings = _strings;
    final scheme = Theme.of(context).colorScheme;
    return _onPhoto(
      data,
      buttons: [
        _button(strings.profileShow, () => widget.onOpen(const ShowPart())),
        WeCanButton(
          label: strings.profileStayHiddenNow,
          kind: WeCanButtonKind.tonal,
          onPressed: () => setState(() => _isReady = false),
        ),
      ],
      sheet: PageInset(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  strings.profileReady,
                  textScaler: TextScaler.noScaling,
                  style: AppTypography.day.style(scheme.primary),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            Text(
              strings.profileReadyBody,
              style: AppTypography.body.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A quiet sentence below the buttons.
class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppTypography.footnote.style(AppPanelColors.of(context).secondary),
  );
}
