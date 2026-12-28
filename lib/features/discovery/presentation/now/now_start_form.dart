import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/inputs/time_dial.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/now_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/category_chips.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/note_field.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_heading.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_layout.dart';
import 'package:we_can/features/discovery/presentation/widgets/panel_link.dart';

/// Says that the person is free: for how long, for what, and who may know.
///
/// It starts with what they said last time, except for the note, which was
/// about that moment. The page asks for no position and no place.
class NowStartForm extends StatefulWidget {
  const NowStartForm({
    required this.data,
    required this.now,
    required this.text,
    required this.isBusy,
    required this.onStart,
    required this.onSeeOthers,
    required this.onClose,
    super.key,
  });

  final NowData data;
  final DateTime now;
  final DiscoveryText text;
  final bool isBusy;

  /// Starts the session. Returns a refusal about the note, which the person
  /// can correct here; the page handles everything else.
  final Future<AppException?> Function(NowChoices choices) onStart;
  final VoidCallback onSeeOthers;
  final VoidCallback onClose;

  @override
  State<NowStartForm> createState() => _NowStartFormState();
}

class _NowStartFormState extends State<NowStartForm> {
  final _note = TextEditingController();
  late int _minutes;
  late String? _category;
  late NowAudience _audience;
  String? _error;

  @override
  void initState() {
    super.initState();
    final last = widget.data.own.choices;
    _minutes = NowChoices.lengths.contains(last.minutes)
        ? last.minutes
        : const NowChoices().minutes;
    _category = widget.data.categories.any((one) => one.code == last.category)
        ? last.category
        : null;
    _audience = last.audience;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _error = null);
    final refusal = await widget.onStart(
      NowChoices(
        minutes: _minutes,
        category: _category,
        note: _note.text.trim(),
        audience: _audience,
      ),
    );
    if (refusal == null || !mounted) return;
    setState(() => _error = actionFailureText(refusal, widget.text.strings));
  }

  void _toggleAudience() {
    AppHaptics.selection();
    setState(
      () => _audience = switch (_audience) {
        NowAudience.nearby => NowAudience.connections,
        NowAudience.connections => NowAudience.nearby,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.text.strings;
    final colors = AppPanelColors.of(context);
    String describe(int minutes) => nowLengthText(minutes, strings);
    final ends = strings.nowEnds(
      widget.text.time(widget.now.add(Duration(minutes: _minutes))),
    );
    return NowLayout(
      onClose: widget.onClose,
      actions: [
        WeCanButton(
          label: strings.nowStart,
          kind: WeCanButtonKind.onFeature,
          loading: widget.isBusy,
          onPressed: _start,
        ),
        PanelLink(label: strings.nowSeeOthers, onTap: widget.onSeeOthers),
      ],
      children: [
        NowHeading(
          title: strings.nowPageTitle,
          titleStyle: AppTypography.poster,
        ),
        TimeDial(
          stops: NowChoices.lengths,
          value: _minutes,
          size: NowLayout.ringSize(context),
          label: strings.nowDialLabel,
          describe: describe,
          onChanged: (minutes) => setState(() => _minutes = minutes),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.smallMedium),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    describe(_minutes),
                    style: AppTypography.dial.style(colors.onFeature),
                  ),
                  Text(
                    ends,
                    style: AppTypography.callout.style(
                      colors.onFeatureSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.data.categories.isNotEmpty)
          CategoryChips(
            categories: widget.data.categories,
            chosen: _category,
            onChanged: (category) => setState(() => _category = category),
          ),
        NowInset(
          child: NoteField(
            controller: _note,
            enabled: !widget.isBusy,
            error: _error,
            onChanged: () => setState(() => _error = null),
          ),
        ),
        NowInset(
          child: Pressable(
            onTap: _toggleAudience,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTapTarget,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.small,
                children: [
                  AppIcon(
                    AppIcons.eye,
                    size: 20,
                    color: colors.onFeatureSecondary,
                  ),
                  Flexible(
                    child: Text(
                      nowAudienceText(_audience, widget.data.own.area, strings),
                      style: AppTypography.subheadline.style(
                        colors.onFeatureSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
