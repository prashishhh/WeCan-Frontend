import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_words.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_frame.dart';

/// Everything the person can change about their profile. A tap on an answer
/// opens its own page; only showing the age is changed right here.
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<ProfilePart> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage>
    with ActionRunner {
  /// What the switch shows while the change is on its way.
  bool? _showsAge;

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onOpen(const FinishPart());

  @override
  Future<void> reload() =>
      ref.read(profileControllerProvider.notifier).reload();

  Future<void> _showAge(ProfileData data, {required bool shows}) async {
    if (isBusy) return;
    unawaited(AppHaptics.selection());
    _showsAge = shows;
    await run(
      () => ref
          .read(profileControllerProvider.notifier)
          .save(data.answers.copyWith(showsAge: shows)),
    );
    if (mounted) setState(() => _showsAge = null);
  }

  @override
  Widget build(BuildContext context) => ProfileFrame(
    isStep: true,
    onBack: widget.onBack,
    onSessionEnded: widget.onSessionEnded,
    builder: _page,
  );

  Widget _page(BuildContext context, ProfileData data) {
    final strings = AppLocalizations.of(context);
    final answers = data.answers;
    final names = data.names;
    final showsAge = _showsAge ?? answers.showsAge;
    final age = data.profile.age;
    return AskPage(
      title: strings.profileEdit,
      isStep: true,
      onBack: widget.onBack,
      children: [
        PageInset(
          child: _Strip(
            photos: data.photos.placed,
            onTap: () => widget.onOpen(const PhotosPart()),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        for (final (label, value, part) in [
          (
            strings.profileAbout,
            answers.bio,
            const QuestionPart(ProfileQuestion.about),
          ),
          (
            strings.profileLookingFor,
            data.intentsText(strings),
            const QuestionPart(ProfileQuestion.intents),
          ),
          (
            strings.profileInto,
            data.interestsText,
            const QuestionPart(ProfileQuestion.interests),
          ),
          (
            strings.profileCity,
            answers.area?.name ?? '',
            const QuestionPart(ProfileQuestion.area),
          ),
          (
            strings.profileLanguages,
            data.languagesText,
            const QuestionPart(ProfileQuestion.languages),
          ),
          (
            strings.profileNames,
            strings.profileNamesBoth(names.displayName, names.username),
            const NamesPart(),
          ),
        ])
          _Row(label: label, value: value, onTap: () => widget.onOpen(part)),
        const SizedBox(height: AppSpacing.smallMedium),
        PageInset(
          child: MergeSemantics(
            child: Row(
              spacing: AppSpacing.medium,
              children: [
                Expanded(
                  child: _Answer(
                    label: strings.profileShowAge,
                    value: showsAge
                        ? strings.profileAgeOn(age)
                        : strings.profileAgeOff(age),
                    isLabelLarge: true,
                  ),
                ),
                Switch.adaptive(
                  value: showsAge,
                  onChanged: (shows) => _showAge(data, shows: shows),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The photos side by side, with room for the ones that can be added.
class _Strip extends StatelessWidget {
  const _Strip({required this.photos, required this.onTap});

  final List<ProfilePhoto> photos;
  final VoidCallback onTap;

  static const _shape = 0.82;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Pressable(
      onTap: onTap,
      label: strings.photosTitle,
      radius: AppRadius.large,
      child: Row(
        spacing: AppSpacing.small,
        children: [
          for (var place = 0; place < ProfilePhoto.most; place++)
            Expanded(
              child: AspectRatio(
                aspectRatio: _shape,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.large),
                  child: place < photos.length
                      ? Photo(photos[place].links.small)
                      : ColoredBox(
                          color: AppPanelColors.of(context).card,
                          // Only the next free place asks for one.
                          child: place > photos.length
                              ? null
                              : Center(
                                  child: Text(
                                    strings.profileAdd,
                                    textScaler: TextScaler.noScaling,
                                    style: AppTypography.subheadline
                                        .withWeight(FontWeight.w600)
                                        .style(
                                          Theme.of(context).colorScheme.primary,
                                        ),
                                  ),
                                ),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.onTap});

  final String label;

  /// Empty while there is none.
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: PageInset(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.smallMedium),
        child: _Answer(label: label, value: value),
      ),
    ),
  );
}

class _Answer extends StatelessWidget {
  const _Answer({
    required this.label,
    required this.value,
    this.isLabelLarge = false,
  });

  final String label;
  final String value;

  /// For something that is on or off: its name matters more than what it
  /// leads to.
  final bool isLabelLarge;

  static const _maxScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = AppTypography.subheadline.style(
      AppPanelColors.of(context).secondary,
    );
    final isOpen = value.isEmpty;
    final large = AppTypography.title2.style(
      isOpen ? scheme.primary : scheme.onSurface,
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxScale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.extraSmall / 2,
        children: [
          Text(label, style: isLabelLarge ? large : small),
          Text(
            isOpen ? AppLocalizations.of(context).profileAdd : value,
            style: isLabelLarge ? small : large,
          ),
        ],
      ),
    );
  }
}
