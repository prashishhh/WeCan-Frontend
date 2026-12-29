import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/inputs/headline_field.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/area/city_search.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_pending.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/list_filter.dart';
import 'package:we_can/features/discovery/presentation/make_community/community_refusal.dart';
import 'package:we_can/features/discovery/presentation/make_community/widgets/option_card.dart';
import 'package:we_can/features/discovery/presentation/widgets/word_choices.dart';

/// Changes one answer of a community that is open. It is saved by itself,
/// and says whether the team looks at it first.
class CommunityAnswerPage extends ConsumerStatefulWidget {
  const CommunityAnswerPage({
    required this.communityId,
    required this.answer,
    required this.onClose,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final String communityId;
  final CommunityAnswer answer;
  final VoidCallback onClose;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<CommunityAnswerPage> createState() =>
      _CommunityAnswerPageState();
}

class _CommunityAnswerPageState extends ConsumerState<CommunityAnswerPage>
    with ActionRunner {
  final _text = TextEditingController();

  /// As it was when the page opened, and as it is now. Null until the
  /// community has loaded.
  CommunityForm? _before;
  late CommunityForm _form;
  String? _problem;

  AppLocalizations get _strings => AppLocalizations.of(context);
  ItemRef get _ref => ItemRef(ItemType.community, widget.communityId);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() =>
      ref.read(itemControllerProvider(_ref).notifier).reload();

  void _begin(CommunityDetails details) {
    if (_before != null) return;
    final form = CommunityForm.of(details);
    _before = form;
    _form = form;
    _text.text = switch (widget.answer) {
      CommunityAnswer.name => form.name,
      CommunityAnswer.about => form.description,
      CommunityAnswer.rules => form.rules,
      _ => '',
    };
  }

  void _change(CommunityForm form) => setState(() {
    _form = form;
    _problem = null;
  });

  bool get _isChanged => _before != null && _form != _before;

  Future<void> _close() async {
    if (isBusy) return;
    if (_isChanged) {
      final sure = await showConfirmSheet(
        context,
        title: _strings.makeCommunityLeaveTitle,
        message: _strings.makeCommunityLeaveBody,
        confirmLabel: _strings.makePlanLeave,
        cancelLabel: _strings.makePlanStay,
      );
      if (!sure || !mounted) return;
    }
    widget.onClose();
  }

  Future<void> _save() async {
    if (!_isChanged) return widget.onClose();
    var waits = false;
    CommunityRefusal? refusal;
    final worked = await run(() async {
      try {
        await ref.read(itemControllerProvider(_ref).notifier).change((_) async {
          waits = await ref
              .read(communityMakerProvider)
              .update(widget.communityId, _form);
        });
      } on AppException catch (error) {
        refusal = mounted ? communityRefusal(error, _strings) : null;
        if (refusal == null) rethrow;
      }
    });
    if (!worked || !mounted) return;
    if (refusal case (:final message, step: _, field: _)) {
      unawaited(AppHaptics.warning());
      return setState(() => _problem = message);
    }
    unawaited(AppHaptics.success());
    ref.invalidate(itemListProvider);
    say(waits ? _strings.editCommunitySent : _strings.editCommunitySaved);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final details = ref.watchCommunity(widget.communityId);
    if (details == null) {
      return CommunityPending(
        communityId: widget.communityId,
        onBack: widget.onClose,
        onSessionEnded: widget.onSessionEnded,
      );
    }
    _begin(details);
    final problem = _problem;
    return PopScope(
      canPop: !isBusy && !_isChanged,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: AskPage(
        onBack: _close,
        title: switch (widget.answer) {
          CommunityAnswer.name => _strings.editCommunityName,
          CommunityAnswer.about => _strings.communityAbout,
          CommunityAnswer.rules => _strings.communityRules,
          CommunityAnswer.kind => _strings.makeCommunityKind,
          CommunityAnswer.place => _strings.makeCommunityPlace,
          CommunityAnswer.visibility => _strings.makeCommunitySee,
          CommunityAnswer.joining => _strings.makeCommunityJoin,
        },
        note: _note(details),
        buttonLabel: _strings.save,
        isBusy: isBusy,
        onDone: _form.isComplete && problem == null ? _save : null,
        children: [
          ..._answers(),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.smallMedium),
              child: PageInset(child: AskHint(problem, tone: HintTone.bad)),
            ),
        ],
      ),
    );
  }

  /// When others will see the change.
  String _note(CommunityDetails details) => switch (widget.answer) {
    CommunityAnswer.name ||
    CommunityAnswer.about ||
    CommunityAnswer.rules => _strings.editCommunityTextNote,
    CommunityAnswer.kind ||
    CommunityAnswer.place => _strings.editCommunityChoiceNote,
    CommunityAnswer.visibility =>
      _form.visibility.index < details.visibility.index
          ? _strings.editCommunityChoiceNote
          : _strings.editCommunityNarrower,
    CommunityAnswer.joining => _strings.editCommunityAtOnce,
  };

  List<Widget> _answers() => switch (widget.answer) {
    CommunityAnswer.name => _field(
      CommunityForm.longestName,
      (text) => _form.copyWith(name: text),
      label: _strings.editCommunityName,
    ),
    CommunityAnswer.about => _field(
      CommunityForm.longestDescription,
      (text) => _form.copyWith(description: text),
      label: _strings.communityAbout,
    ),
    CommunityAnswer.rules => _field(
      CommunityForm.longestRules,
      (text) => _form.copyWith(rules: text),
      label: _strings.communityRules,
    ),
    CommunityAnswer.kind => [
      WordChoices(
        choices:
            ref.watch(listCategoriesProvider(ItemType.community)).value ??
            const <Choice>[],
        chosen: {?_form.category},
        // Another word takes the place of the chosen one.
        most: 2,
        onChanged: (codes) {
          final code = codes.where((one) => one != _form.category).firstOrNull;
          if (code != null) _change(_form.copyWith(category: code));
        },
      ),
    ],
    CommunityAnswer.place => [
      PageInset(
        child: Wrap(
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: [
            for (final scope in CommunityScope.values)
              WordChip(
                label: _strings.makeCommunityScope(scope.name),
                isChosen: scope == _form.scope,
                isTall: true,
                onTap: () => _change(_form.copyWith(scope: scope)),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.large),
      if (_form.scope == CommunityScope.global)
        PageInset(child: AskHint(_strings.makeCommunityGlobal))
      else
        CitySearch(
          chosen: _form.area,
          onChanged: (area) => _change(_form.copyWith(area: area)),
        ),
    ],
    CommunityAnswer.visibility => [
      VisibilityChoices(
        chosen: _form.visibility,
        onTap: (one) => _change(_form.copyWith(visibility: one)),
      ),
    ],
    CommunityAnswer.joining => [
      for (final rule in JoiningRule.values)
        BigWord(
          label: _strings.makeCommunityJoining(rule.name),
          isChosen: rule == _form.joining,
          onTap: () => _change(_form.copyWith(joining: rule)),
        ),
    ],
  };

  List<Widget> _field(
    int longest,
    CommunityForm Function(String text) edit, {
    required String label,
  }) {
    final used = _text.text.characters.length;
    return [
      PageInset(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.smallMedium,
          children: [
            HeadlineField(
              controller: _text,
              label: label,
              longest: longest,
              enabled: !isBusy,
              autofocus: true,
              onChanged: () => _change(edit(_text.text)),
            ),
            Text(
              _strings.nowNoteCount(used, longest),
              semanticsLabel: _strings.applyCountLabel(longest - used),
              style: AppTypography.footnote.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
          ],
        ),
      ),
    ];
  }
}
