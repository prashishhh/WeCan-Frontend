import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/area/area_picker.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_frame.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_head.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_pending.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/item_list_controller.dart';
import 'package:we_can/features/discovery/presentation/lists/list_filter.dart';
import 'package:we_can/features/discovery/presentation/make_community/community_refusal.dart';
import 'package:we_can/features/discovery/presentation/make_community/widgets/community_steps.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';

/// Makes a community: four short questions and a look at what others will
/// see. With a [draftId] it goes on with a draft, also one that the team
/// gave back.
///
/// Nothing is sent before the last page.
class MakeCommunityPage extends ConsumerStatefulWidget {
  const MakeCommunityPage({
    required this.onOpen,
    required this.onClose,
    required this.onOpenCommunity,
    required this.onFinishProfile,
    required this.onSessionEnded,
    this.draftId,
    super.key,
  });

  final String? draftId;

  /// Opens a page over this one, such as the photo.
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onClose;

  /// Opens the page of the new community in place of this one.
  final ValueChanged<String> onOpenCommunity;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<MakeCommunityPage> createState() => _MakeCommunityPageState();
}

enum _Stage { questions, preview, sent, limit }

class _MakeCommunityPageState extends ConsumerState<MakeCommunityPage>
    with ActionRunner {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _rules = TextEditingController();

  var _stage = _Stage.questions;
  var _step = CommunityStep.name;
  var _form = const CommunityForm();

  /// As the backend has it. Null before the first time.
  CommunityForm? _saved;
  late String? _savedId = widget.draftId;
  CommunityRefusal? _refusal;

  /// How it stands once it was sent.
  CommunityStatus? _status;

  /// When the next one can be made.
  DateTime? _nextAt;

  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _rules.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() async => _refreshLists();

  ItemRef? get _ref => switch (_savedId) {
    final id? => ItemRef(ItemType.community, id),
    null => null,
  };

  void _refreshLists() {
    ref
      ..invalidate(ownEntriesProvider)
      ..invalidate(homeControllerProvider);
    if (_ref case final community?) {
      ref.invalidate(itemControllerProvider(community));
    }
  }

  void _take(CommunityForm form) {
    _name.text = form.name;
    _description.text = form.description;
    _rules.text = form.rules;
    _form = form;
    _saved = form;
  }

  void _change(CommunityForm form) => setState(() {
    _form = form;
    _refusal = null;
  });

  void _goTo(_Stage stage, [CommunityStep step = CommunityStep.who]) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _stage = stage;
      _step = step;
    });
  }

  bool get _isChanged => _saved == null ? !_form.isEmpty : _form != _saved;

  Future<void> _close() async {
    if (isBusy) return;
    if (_stage != _Stage.sent && _isChanged) {
      final sure = await showConfirmSheet(
        context,
        title: _strings.makeCommunityLeaveTitle,
        message: _saved == null
            ? _strings.makeCommunityLeaveBody
            : _strings.makePlanLeaveBody,
        confirmLabel: _strings.makePlanLeave,
        cancelLabel: _strings.makePlanStay,
      );
      if (!sure || !mounted) return;
    }
    widget.onClose();
  }

  void _back() {
    if (isBusy) return;
    switch (_stage) {
      case _Stage.sent:
        widget.onClose();
      case _Stage.limit:
        _goTo(_Stage.preview);
      case _Stage.preview:
        _goTo(_Stage.questions);
      case _Stage.questions when _step == CommunityStep.name:
        unawaited(_close());
      case _Stage.questions:
        _goTo(_Stage.questions, CommunityStep.values[_step.index - 1]);
    }
  }

  void _next() => _step == CommunityStep.who
      ? _goTo(_Stage.preview)
      : _goTo(_Stage.questions, CommunityStep.values[_step.index + 1]);

  Future<void> _chooseArea() async {
    final choice = await showAreaPicker(context, isAway: false);
    final area = choice?.area;
    if (area != null && mounted) _change(_form.copyWith(area: area));
  }

  // Sending.

  /// Saves the answers as a draft, unless the backend has them already.
  Future<void> _save() async {
    final maker = ref.read(communityMakerProvider);
    final form = _form;
    final id = _savedId;
    if (id == null) {
      _savedId = await _create(form);
    } else if (form != _saved) {
      await maker.update(id, form);
    }
    _saved = form;
  }

  /// Making one has no id of its own to repeat. When an answer got lost,
  /// the draft may be there already, and is taken up instead of a second.
  Future<String> _create(CommunityForm form) async {
    try {
      return await ref.read(communityMakerProvider).create(form);
    } on AppException catch (error) {
      if (error.failure != AppFailure.rateLimited) rethrow;
      final own = await ref
          .read(listRepositoryProvider)
          .own(ItemType.community);
      final draft = own
          .where(
            (one) =>
                one.standing == OwnStanding.draft &&
                one.title == form.name.trim(),
          )
          .firstOrNull;
      if (draft == null) rethrow;
      await ref.read(communityMakerProvider).update(draft.ref.id, form);
      return draft.ref.id;
    }
  }

  Future<void> _send() async {
    CommunityStatus? status;
    if (!await _try(() async {
      await _save();
      status = await ref.read(communityMakerProvider).publish(_savedId!);
    })) {
      return;
    }
    _refreshLists();
    unawaited(AppHaptics.success());
    setState(() {
      _status = status;
      _stage = _Stage.sent;
    });
  }

  Future<void> _keep() async {
    if (!await _try(_save)) return;
    _refreshLists();
    say(_strings.makeCommunityDraftSaved);
    widget.onClose();
  }

  /// A photo belongs to a community that is saved, so the draft comes
  /// first.
  Future<void> _openCover() async {
    if (!await _try(_save)) return;
    _refreshLists();
    setState(() {});
    widget.onOpen(CommunityPartDestination(_savedId!, CommunityPart.cover));
  }

  /// Runs [send] and leads back to the answer that was refused. Returns
  /// whether it worked.
  Future<bool> _try(Future<void> Function() send) async {
    AppException? refused;
    final worked = await run(() async {
      try {
        await send();
      } on AppException catch (error) {
        final canExplain =
            mounted &&
            (error.failure == AppFailure.rateLimited ||
                communityRefusal(error, _strings) != null);
        if (!canExplain) rethrow;
        refused = error;
      }
    });
    if (!mounted) return false;
    final error = refused;
    if (error == null) return worked;
    unawaited(AppHaptics.warning());
    final refusal = communityRefusal(error, _strings);
    if (refusal != null) {
      _goTo(_Stage.questions, refusal.step);
      setState(() => _refusal = refusal);
    } else if (_savedId == null) {
      final wait = error.retryAfter;
      _nextAt = wait == null ? null : ref.read(clockProvider)().add(wait);
      _goTo(_Stage.limit);
    } else {
      say(actionFailureText(error, _strings));
    }
    return false;
  }

  // The pages.

  @override
  Widget build(BuildContext context) {
    if (widget.draftId case final id? when _saved == null) {
      final details = ref.watchCommunity(id);
      if (details == null) {
        return CommunityPending(
          communityId: id,
          onBack: widget.onClose,
          onSessionEnded: widget.onSessionEnded,
        );
      }
      _take(CommunityForm.of(details));
    }
    return PopScope(
      canPop: _stage == _Stage.sent,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnimatedSwitcher(
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.normal,
        child: KeyedSubtree(
          key: ValueKey((_stage, _step)),
          child: switch (_stage) {
            _Stage.questions => _question(),
            _Stage.preview => _preview(),
            _Stage.sent => _sent(),
            _Stage.limit => _limit(),
          },
        ),
      ),
    );
  }

  Widget _question() {
    // Without another choice it is where the person is looking.
    final home = ref.watch(
      homeControllerProvider.select((state) => state.value?.home.area),
    );
    if (_form.area == null && home != null) {
      _form = _form.copyWith(area: home);
    }
    final form = _form;
    final refusal = _refusal?.step == _step ? _refusal : null;
    final categories = ref.watch(listCategoriesProvider(ItemType.community));
    return QuestionLayout(
      isFirst: _step == CommunityStep.name,
      title: _strings.makeCommunityStep(
        _step.index + 1,
        CommunityStep.values.length,
      ),
      onBack: _back,
      nextLabel: _step == CommunityStep.who
          ? _strings.makeCommunityPreview
          : null,
      onNext:
          switch (_step) {
            CommunityStep.name => form.hasName,
            CommunityStep.words => form.hasWords,
            CommunityStep.place => form.hasPlace,
            CommunityStep.who => form.isComplete,
          }
          ? _next
          : null,
      children: [
        switch (_step) {
          CommunityStep.name => CommunityNameStep(
            form: form,
            name: _name,
            categories: categories.value ?? const <Choice>[],
            onRetryCategories: categories.hasError && !categories.isLoading
                ? () =>
                      ref.invalidate(listCategoriesProvider(ItemType.community))
                : null,
            refusal: refusal,
            onChanged: _change,
          ),
          CommunityStep.words => CommunityWordsStep(
            form: form,
            description: _description,
            rules: _rules,
            refusal: refusal,
            onChanged: _change,
          ),
          CommunityStep.place => CommunityPlaceStep(
            form: form,
            refusal: refusal,
            onChanged: _change,
            onArea: _chooseArea,
          ),
          CommunityStep.who => CommunityWhoStep(
            form: form,
            refusal: refusal,
            onChanged: _change,
          ),
        },
      ],
    );
  }

  Widget _preview() {
    final scheme = Theme.of(context).colorScheme;
    final id = _savedId;
    final details = id == null ? null : ref.watchCommunity(id);
    final next = details?.newCover;
    final cover = next != null && !next.isRefused
        ? next.links
        : details?.item.cover;
    final category = ref
        .watch(listCategoriesProvider(ItemType.community))
        .value
        ?.where((one) => one.code == _form.category)
        .firstOrNull
        ?.name;
    final place = _form.scope == CommunityScope.global
        ? _strings.communityEverywhere
        : _form.area?.name;
    Widget words(String text) =>
        Text(text, style: AppTypography.body.style(scheme.onSurface));
    Widget half(String label, VoidCallback onPressed) => WeCanButton(
      label: label,
      kind: WeCanButtonKind.tonal,
      onPressed: isBusy ? null : onPressed,
    );
    final photo = half(
      cover == null
          ? _strings.makeCommunityAddPhoto
          : _strings.makeCommunityChangePhoto,
      _openCover,
    );
    final keep = half(_strings.makeCommunityDraft, _keep);
    final isLarge = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    return CommunityFrame(
      cover: cover,
      toolbar: PlanToolbar(isStep: true, onClose: _back),
      bottom: [
        EdgeNote(_strings.makeCommunityTeam),
        WeCanButton(
          label: _strings.communitySend,
          loading: isBusy,
          onPressed: _send,
        ),
        if (isLarge) ...[
          photo,
          keep,
        ] else
          Row(
            spacing: AppSpacing.small,
            children: [
              Expanded(child: photo),
              Expanded(child: keep),
            ],
          ),
      ],
      list: (room) => CustomScrollView(
        slivers: [
          room,
          CommunitySheet(
            child: PageInset(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CommunityName(_form.name.trim()),
                  const SizedBox(height: AppSpacing.extraSmall),
                  Text(
                    [?place, ?category].join(', '),
                    style: AppTypography.callout.style(
                      AppPanelColors.of(context).secondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  words(_form.description.trim()),
                  const SizedBox(height: AppSpacing.large),
                  Semantics(
                    header: true,
                    child: Text(
                      _strings.communityRules,
                      style: AppTypography.title2
                          .withWeight(FontWeight.w700)
                          .style(scheme.onSurface),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.small),
                  words(_form.rules.trim()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// From here on two labels do not fit beside each other.
  static const _largeText = 1.2;

  Widget _sent() {
    final name = _form.name.trim();
    final waits = _status != CommunityStatus.active;
    return _message(
      title: waits
          ? _strings.communityWaitingTitle
          : _strings.makeCommunityOpen(name),
      body: waits
          ? _strings.makeCommunitySent(name)
          : _strings.makeCommunityOpenBody,
      label: _strings.makeCommunitySeeIt,
      onNext: () => widget.onOpenCommunity(_savedId!),
      onBack: widget.onClose,
    );
  }

  Widget _limit() {
    final next = _nextAt;
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    return _message(
      title: _strings.makeCommunityLimitTitle,
      body: next == null
          ? _strings.makeCommunityLimitBodyLater
          : _strings.makeCommunityLimitBody(text.dayAtTime(next)),
      label: _strings.makeCommunityOkay,
      onNext: _back,
      onBack: _close,
    );
  }

  static const _maxTitleScale = 1.4;

  Widget _message({
    required String title,
    required String body,
    required String label,
    required VoidCallback onNext,
    required VoidCallback onBack,
  }) {
    final colors = AppPanelColors.of(context);
    return QuestionLayout(
      isFirst: true,
      onBack: onBack,
      nextLabel: label,
      onNext: onNext,
      children: [
        SizedBox(height: MediaQuery.sizeOf(context).height / 6),
        PageInset(
          child: Semantics(
            liveRegion: true,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxTitleScale,
              child: Text(
                title,
                style: AppTypography.display.style(colors.onFeature),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        PageInset(
          child: Text(
            body,
            style: AppTypography.body.style(colors.onFeatureSecondary),
          ),
        ),
      ],
    );
  }
}
