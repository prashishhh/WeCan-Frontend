import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/profile/answer_draft.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_frame.dart';
import 'package:we_can/features/discovery/presentation/profile/widgets/profile_question_view.dart';

/// Changes one answer of the person's own profile. It is saved by itself,
/// and leaving with a change that is not saved asks first.
class ProfileQuestionPage extends ConsumerStatefulWidget {
  const ProfileQuestionPage({
    required this.question,
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final ProfileQuestion question;
  final VoidCallback onClose;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ProfileQuestionPage> createState() =>
      _ProfileQuestionPageState();
}

class _ProfileQuestionPageState extends ConsumerState<ProfileQuestionPage>
    with ActionRunner, AnswerDraft {
  var _hasBegun = false;

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  Future<void> _leave(ProfileData data) async {
    if (isBusy) return;
    if (await mayLeave(data, widget.question) && mounted) _close();
  }

  Future<void> _save(ProfileData data) async {
    if (await save(data) && mounted) _close();
  }

  void _close() {
    forget();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) => ProfileFrame(
    onBack: widget.onClose,
    onSessionEnded: widget.onSessionEnded,
    builder: (context, data) {
      if (!_hasBegun) {
        _hasBegun = true;
        beginText(data);
      }
      return PopScope(
        canPop: !isBusy && !isChanged(data),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave(data);
        },
        child: ProfileQuestionView(
          question: widget.question,
          data: data,
          answers: answersOf(data),
          bio: bio,
          refusal: refusal,
          isBusy: isBusy,
          onChanged: change,
          onBack: () => _leave(data),
          buttonLabel: AppLocalizations.of(context).save,
          onDone: () => _save(data),
        ),
      );
    },
  );
}
