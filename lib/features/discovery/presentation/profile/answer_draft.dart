import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_question_view.dart';

/// Keeps the answers of a page while they are being changed, saves them,
/// and asks before a change is lost.
mixin AnswerDraft<T extends ConsumerStatefulWidget> on ActionRunner<T> {
  final bio = TextEditingController();

  /// Null while nothing was changed.
  ProfileAnswers? _draft;

  /// Why the text was refused, until it changes.
  AppException? refusal;

  @override
  void dispose() {
    bio.dispose();
    super.dispose();
  }

  @override
  Future<void> reload() =>
      ref.read(profileControllerProvider.notifier).reload();

  ProfileAnswers answersOf(ProfileData data) => _draft ?? data.answers;

  /// Takes up the saved text. Called before the question about it shows.
  void beginText(ProfileData data) => bio.text = answersOf(data).bio;

  void change(ProfileAnswers answers) => setState(() {
    _draft = answers;
    refusal = null;
  });

  bool isChanged(ProfileData data) {
    final draft = _draft;
    if (draft == null) return false;
    final saved = data.answers;
    return !setEquals(draft.intents, saved.intents) ||
        !setEquals(draft.interests, saved.interests) ||
        !setEquals(draft.languages, saved.languages) ||
        draft.area != saved.area ||
        draft.bio.trim() != saved.bio;
  }

  void forget() => _draft = null;

  /// Returns whether everything is saved now.
  Future<bool> save(ProfileData data) async {
    if (!isChanged(data)) return true;
    final draft = _draft!;
    AppException? aboutText;
    final worked = await run(() async {
      try {
        await ref
            .read(profileControllerProvider.notifier)
            .save(draft.copyWith(bio: draft.bio.trim()));
      } on AppException catch (error) {
        if (!isAboutText(error) && error.code != 'invalid_bio') rethrow;
        aboutText = error;
      }
    });
    if (!mounted) return false;
    if (aboutText != null) setState(() => refusal = aboutText);
    if (!worked || aboutText != null) return false;
    forget();
    return true;
  }

  /// Asks what happens to a change that is not saved. Returns whether the
  /// page may be left.
  Future<bool> mayLeave(ProfileData data, ProfileQuestion question) async {
    if (!isChanged(data)) return true;
    final strings = AppLocalizations.of(context);
    final canSave =
        refusal == null &&
        canSaveAnswer(
          question,
          answersOf(data),
          isVisible: data.profile.isVisible,
        );
    if (!canSave) {
      return showConfirmSheet(
        context,
        title: strings.profileLeaveTitle,
        message: strings.profileLeaveBody,
        confirmLabel: strings.profileLeaveUnsaved,
        cancelLabel: strings.profileKeepWriting,
      );
    }
    final keeps = await showAppSheet<bool>(
      context,
      builder: (context) => SheetBody(
        title: strings.profileKeepTitle,
        message: strings.profileKeepBody,
        children: [
          WeCanButton(
            label: strings.save,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: AppSpacing.small),
          WeCanButton(
            label: strings.profileLeaveUnsaved,
            kind: WeCanButtonKind.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
    if (!mounted || keeps == null) return false;
    return !keeps || await save(data);
  }
}
