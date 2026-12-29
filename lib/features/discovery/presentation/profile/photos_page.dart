import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/profile/choose_photo.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/notice_sheet.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_frame.dart';

/// The person's photos: how the check of each one stands, their order,
/// changing and removing them, and adding more.
class PhotosPage extends ConsumerStatefulWidget {
  const PhotosPage({
    required this.onUsePhoto,
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final UsePhoto onUsePhoto;
  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PhotosPage> createState() => _PhotosPageState();
}

enum _Choice { makeFirst, change, remove }

class _PhotosPageState extends ConsumerState<PhotosPage> with ActionRunner {
  AppLocalizations get _strings => AppLocalizations.of(context);

  ProfileController get _controller =>
      ref.read(profileControllerProvider.notifier);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() => _controller.reload();

  Future<void> _choose({String? replaces}) async {
    if (isBusy) return;
    final sent = await choosePhoto(
      ref,
      replaces: replaces,
      use: widget.onUsePhoto,
      onUnreadable: () => say(_strings.coverNotReadable),
    );
    if (sent && mounted) say(_strings.photoSent);
  }

  Future<void> _openMenu(
    ProfileData data,
    ProfilePhoto photo,
    String name,
  ) async {
    final strings = _strings;
    final canLead =
        photo.hasPlace && data.photos.placed.firstOrNull?.id != photo.id;
    final choice = await showAppSheet<_Choice>(
      context,
      builder: (context) => SheetBody(
        title: name,
        children: [
          for (final (choice, label) in [
            if (canLead) (_Choice.makeFirst, strings.photosFirst),
            // One that waits to replace another is changed there.
            if (photo.replaces == null)
              (_Choice.change, strings.photosChangeThis),
            (_Choice.remove, strings.photosRemove),
          ])
            SheetRow(
              label: label,
              isDanger: choice == _Choice.remove,
              onTap: () => Navigator.of(context).pop(choice),
            ),
        ],
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case _Choice.makeFirst:
        await _makeFirst(data, photo);
      case _Choice.change:
        await _choose(replaces: photo.id);
      case _Choice.remove:
        await _remove(data, photo);
      case null:
        break;
    }
  }

  Future<void> _makeFirst(ProfileData data, ProfilePhoto photo) async {
    final strings = _strings;
    var needsFace = photo.isApproved && !photo.showsFace;
    if (!needsFace) {
      await run(() async {
        try {
          await _controller.orderPhotos([
            photo.id,
            for (final other in data.photos.placed)
              if (other.id != photo.id) other.id,
          ]);
        } on AppException catch (error) {
          if (error.code == 'invalid_input') {
            // The list changed meanwhile, for example after a check.
            await reload();
          } else if (error.code != 'first_photo_needs_face') {
            rethrow;
          }
          needsFace = error.code == 'first_photo_needs_face';
        }
      });
    }
    if (!needsFace || !mounted) return;
    await showNoticeSheet(
      context,
      title: strings.photosFaceTitle,
      message: strings.photosFaceBody,
    );
  }

  Future<void> _remove(ProfileData data, ProfilePhoto photo) async {
    final strings = _strings;
    final isOnlyFace = data.photos.isOnlyFace(photo);
    final hides = isOnlyFace && data.profile.isVisible;
    final sure = await showConfirmSheet(
      context,
      title: isOnlyFace
          ? strings.photosRemoveFaceTitle
          : strings.photosRemoveTitle,
      message: hides
          ? strings.photosRemoveFaceVisible
          : isOnlyFace
          ? strings.photosRemoveFaceBody
          : strings.photosRemoveBody,
      confirmLabel: hides
          ? strings.photosRemoveFaceYes
          : strings.photosRemoveYes,
      cancelLabel: strings.photosKeep,
      isDanger: true,
    );
    if (sure && mounted) await run(() => _controller.removePhoto(photo.id));
  }

  @override
  Widget build(BuildContext context) => ProfileFrame(
    isStep: true,
    onBack: widget.onBack,
    onSessionEnded: widget.onSessionEnded,
    builder: _page,
  );

  Widget _page(BuildContext context, ProfileData data) {
    final strings = _strings;
    final photos = data.photos;
    final hasRoom = photos.hasRoom;
    var place = 0;
    return AskPage(
      title: strings.photosTitle,
      hint: AskHint(hasRoom ? strings.photosHint : strings.photosFull),
      isStep: true,
      onBack: widget.onBack,
      buttonLabel: hasRoom ? strings.photosAdd : null,
      isBusy: isBusy,
      onDone: _choose,
      children: [
        if (photos.isEmpty)
          PageInset(child: AskHint(strings.photosNone, tone: HintTone.strong)),
        for (final photo in photos)
          _row(data, photo, photo.hasPlace ? ++place : 0),
      ],
    );
  }

  Widget _row(ProfileData data, ProfilePhoto photo, int place) {
    final strings = _strings;
    final (title, detail) = switch (photo.state) {
      PhotoState.approved => (
        strings.photosPlace('$place'),
        data.profile.isVisible ? strings.photosSeen : strings.photosSeenLater,
      ),
      PhotoState.waiting => (
        strings.photosWaits,
        photo.replaces == null
            ? strings.photosWaitsBody
            : strings.photosWaitsReplacing,
      ),
      PhotoState.refused => (
        strings.photosRefused,
        strings.photosReason((photo.refusal ?? PhotoRefusal.other).name),
      ),
    };
    return _PhotoRow(
      key: ValueKey(photo.id),
      photo: photo,
      title: title,
      detail: detail,
      // Only for a photo that takes no place, when all of them are taken.
      onChange: photo.isRefused && data.photos.hasRoom
          ? () => _choose(replaces: photo.id)
          : null,
      onMore: () => _openMenu(data, photo, title),
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.photo,
    required this.title,
    required this.detail,
    required this.onChange,
    required this.onMore,
    super.key,
  });

  final ProfilePhoto photo;
  final String title;
  final String detail;
  final VoidCallback? onChange;
  final VoidCallback onMore;

  static const _size = Size(104, 128);
  static const _maxScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final onChange = this.onChange;
    return PageInset(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.medium),
        child: Row(
          spacing: AppSpacing.medium,
          children: [
            SizedBox.fromSize(
              size: _size,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: Photo(photo.links.small),
              ),
            ),
            Expanded(
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: _maxScale,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.title3.style(
                        photo.isRefused ? scheme.error : scheme.onSurface,
                      ),
                    ),
                    Text(
                      detail,
                      style: AppTypography.subheadline.style(
                        AppPanelColors.of(context).secondary,
                      ),
                    ),
                    if (onChange != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.small),
                        child: PillButton(
                          label: strings.photosChange,
                          kind: PillKind.quiet,
                          onTap: onChange,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            RoundIconButton(
              icon: AppIcons.more,
              label: strings.photosMore(title.toLowerCase()),
              onTap: onMore,
            ),
          ],
        ),
      ),
    );
  }
}
