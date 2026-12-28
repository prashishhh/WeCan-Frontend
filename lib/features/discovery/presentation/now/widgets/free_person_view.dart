import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_layout.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/note_field.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/time_left_ring.dart';

/// How somebody who is free looks from close by: their photo, their own
/// words, the time they have left, and room for a note to them.
class FreePersonView extends StatelessWidget {
  const FreePersonView({
    required this.free,
    required this.isAsked,
    required this.isBusy,
    required this.requestsLeft,
    required this.now,
    required this.text,
    required this.note,
    required this.noteError,
    required this.onNoteChanged,
    required this.onAsk,
    required this.onOpenProfile,
    required this.onConnect,
    required this.onAnswer,
    required this.onReport,
    required this.onBlock,
    required this.onClose,
    super.key,
  });

  final FreePerson free;
  final bool isAsked;
  final bool isBusy;

  /// Null while it is not known. The server has the last word then.
  final int? requestsLeft;
  final DateTime now;
  final DiscoveryText text;
  final TextEditingController note;
  final String? noteError;
  final VoidCallback onNoteChanged;
  final VoidCallback onAsk;
  final VoidCallback onOpenProfile;
  final VoidCallback onConnect;

  /// Called with the connection request that waits for an answer.
  final ValueChanged<String> onAnswer;
  final VoidCallback onReport;
  final VoidCallback onBlock;
  final VoidCallback onClose;

  /// Faces sit in the upper part of a portrait.
  static const _onFace = Alignment(0, -0.56);
  static const _maxHeadlineScale = 1.4;

  /// From here on the page says how many requests are left.
  static const _few = 5;

  /// On a short phone or with large text only the button stays at the lower
  /// edge, and what stands under it follows the note.
  static const _shortPhone = 620.0;
  static const _largeText = 1.3;

  static bool _isTight(BuildContext context) =>
      MediaQuery.sizeOf(context).height < _shortPhone ||
      MediaQuery.textScalerOf(context).scale(1) >= _largeText;

  @override
  Widget build(BuildContext context) {
    final photo = free.person.photo;
    return Scaffold(
      body: PhotoOr(
        source: photo?.large,
        builder: (context, source, onFailed) => ItemLayout(
          picture: source == null
              ? null
              : Photo(
                  source,
                  preview: photo?.small,
                  alignment: _onFace,
                  onFailed: onFailed,
                ),
          toolbar: Align(
            alignment: AlignmentDirectional.topStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
                vertical: AppSpacing.extraSmall,
              ),
              child: RoundIconButton(
                icon: AppIcons.close,
                label: text.strings.close,
                onPhoto: true,
                onTap: onClose,
              ),
            ),
          ),
          content: _content(context),
          actions: _actions(context),
        ),
      ),
    );
  }

  bool get _isOpen => free.isOpenAt(now);
  bool get _canAsk => _isOpen && !isAsked && requestsLeft != 0;

  Widget _content(BuildContext context) {
    final strings = text.strings;
    final colors = AppPanelColors.of(context);
    final person = free.person;
    final details = free.details;
    final quiet = AppTypography.subheadline.style(colors.onFeatureSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxHeadlineScale,
            child: Text(
              details.headline(strings),
              style: AppTypography.display.style(colors.onFeature),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.smallMedium),
        Row(
          spacing: AppSpacing.medium,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: person.name,
                          style: AppTypography.headline.style(colors.onFeature),
                        ),
                        TextSpan(text: '  @${person.username}', style: quiet),
                      ],
                    ),
                  ),
                  Text(details.about(strings), style: quiet),
                  Text(details.area.name, style: quiet),
                ],
              ),
            ),
            if (_isOpen)
              TimeLeftRing(
                left: free.leftAt(now),
                fraction: free.ringAt(now),
                label: text.timeLeft(free.leftAt(now)),
              ),
          ],
        ),
        if (_canAsk) ...[
          const SizedBox(height: AppSpacing.mediumLarge),
          NoteField(
            controller: note,
            enabled: !isBusy,
            error: noteError,
            onChanged: onNoteChanged,
            hint: strings.nowNoteHint,
          ),
        ],
        if (_isTight(context)) ..._below(context),
        const SizedBox(height: AppSpacing.smallMedium),
      ],
    );
  }

  Widget _actions(BuildContext context) {
    final strings = text.strings;
    // The keyboard leaves little room; the rest comes back after it.
    final isShort =
        _isTight(context) || MediaQuery.viewInsetsOf(context).bottom > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WeCanButton(
          label: !_isOpen
              ? strings.nowOver
              : isAsked
              ? strings.nowAsked
              : strings.nowAsk,
          kind: _canAsk
              ? WeCanButtonKind.onFeature
              : WeCanButtonKind.onFeatureQuiet,
          loading: isBusy,
          onPressed: _canAsk ? onAsk : null,
        ),
        if (isShort)
          const SizedBox(height: AppSpacing.medium)
        else
          ..._below(context),
      ],
    );
  }

  /// The advice for a first meeting, and what else can be done.
  List<Widget> _below(BuildContext context) {
    final strings = text.strings;
    final colors = AppPanelColors.of(context);
    final left = requestsLeft;
    final tip = !_isOpen
        ? null
        : left == 0 && !isAsked
        ? strings.nowNoRequestsLeft
        : left != null && left <= _few && !isAsked
        ? '${strings.nowRequestsLeft(left)} ${strings.nowSafetyTip}'
        : strings.nowSafetyTip;
    return [
      if (tip != null) ...[
        const SizedBox(height: AppSpacing.smallMedium),
        Text(
          tip,
          textAlign: TextAlign.center,
          style: AppTypography.footnote.style(colors.onFeatureSecondary),
        ),
      ],
      _links(strings, colors),
    ];
  }

  Widget _links(AppLocalizations strings, AppPanelColors colors) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: AppSpacing.medium,
    children: [
      _Link(strings.nowProfile, onTap: onOpenProfile),
      ...switch (free.contact) {
        (state: ContactState.none, requestId: _) => [
          _Link(strings.offerConnect, onTap: isBusy ? null : onConnect),
        ],
        (state: ContactState.requestReceived, :final requestId?) => [
          _Link(
            strings.nowConnectAnswer,
            onTap: isBusy ? null : () => onAnswer(requestId),
          ),
        ],
        (state: ContactState.requestSent, requestId: _) => [
          _Link(strings.nowConnectSent),
        ],
        _ => const <Widget>[],
      },
      _Link(strings.reportAction, onTap: isBusy ? null : onReport),
      _Link(strings.blockAction, onTap: isBusy ? null : onBlock),
    ],
  );
}

/// A word under the button. Without [onTap] it only says how things stand.
class _Link extends StatelessWidget {
  const _Link(this.label, {this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final onTap = this.onTap;
    final word = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSpacing.minTapTarget,
        minWidth: AppSpacing.minTapTarget,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          style: AppTypography.subheadline
              .withWeight(FontWeight.w600)
              .style(
                onTap == null ? colors.onFeatureSecondary : colors.onFeature,
              ),
        ),
      ),
    );
    return onTap == null
        ? word
        : Pressable(onTap: onTap, radius: AppRadius.medium, child: word);
  }
}
