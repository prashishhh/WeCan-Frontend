import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_providers.dart';
import 'package:we_can/features/discovery/presentation/make_plan/make_plan_words.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_choices.dart';
import 'package:we_can/features/discovery/presentation/make_plan/widgets/plan_notice.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';
import 'package:we_can/features/discovery/presentation/questions/note_field.dart';
import 'package:we_can/features/discovery/presentation/questions/question_layout.dart';
import 'package:we_can/features/discovery/presentation/questions/question_title.dart';

/// The third question of a plan: the city or municipality, and where to
/// meet in words. Listed places that fit the words are offered below; any
/// other public place can be typed. The phone's position is never asked.
class WhereStep extends ConsumerWidget {
  const WhereStep({
    required this.form,
    required this.place,
    required this.link,
    required this.refusal,
    required this.text,
    required this.onChanged,
    required this.onArea,
    super.key,
  });

  final PlanForm form;
  final TextEditingController place;
  final TextEditingController link;
  final PlanRefusal? refusal;
  final DiscoveryText text;
  final ValueChanged<PlanForm> onChanged;
  final VoidCallback onArea;

  static const _chevron = 20.0;

  void _choose(Place chosen) {
    AppHaptics.selection();
    FocusManager.instance.primaryFocus?.unfocus();
    place.text = chosen.name;
    onChanged(
      form.copyWith(
        placeText: chosen.name,
        place: (value: (id: chosen.id, name: chosen.name)),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = text.strings;
    final colors = AppPanelColors.of(context);
    final refusal = this.refusal;
    final isEvent = form.type == PlanType.event;
    final area = form.area;
    // A chosen place is the headline already. Typing offers others again.
    final places = area == null || form.place != null
        ? null
        : ref.watch(planPlacesProvider((area: area, text: form.placeText)));
    final aboutPlace = switch (refusal?.field) {
      'venue' || 'meetingPlace' || 'placeId' => refusal?.message,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionInset(
          child: NoteField(
            controller: place,
            enabled: true,
            error: aboutPlace,
            onChanged: () => onChanged(
              form.copyWith(placeText: place.text, place: (value: null)),
            ),
            hint: strings.makePlanPlaceHint,
            help: isEvent
                ? strings.makePlanVenueHelp
                : strings.makePlanPlaceHelp,
            look: NoteLook.headline,
            limit: PlanLimits.place,
            isOneLine: true,
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        // The list is a help: while it loads or when it fails, the place
        // can still be typed.
        for (final one in places?.value ?? const <Place>[])
          QuestionInset(
            child: _PlaceRow(place: one, text: text, onTap: () => _choose(one)),
          ),
        if (!isEvent && form.placeText.trim().isNotEmpty)
          PlanChoices<bool>(
            question: strings.makePlanPlaceShown,
            options: [
              (false, strings.makePlanPlaceMembers),
              (true, strings.makePlanPlaceEveryone),
            ],
            chosen: form.isPlacePublic,
            onTap: (isPublic) =>
                onChanged(form.copyWith(isPlacePublic: isPublic)),
          ),
        const SizedBox(height: AppSpacing.medium),
        QuestionInset(child: _areaRow(strings, colors)),
        if (refusal != null &&
            aboutPlace == null &&
            refusal.field != 'onlineLink')
          PlanNotice(refusal.message),
        if (isEvent) ...[
          QuestionTitle(strings.makePlanLink, hint: strings.nowOptional),
          QuestionInset(
            child: NoteField(
              controller: link,
              enabled: true,
              error: refusal?.field == 'onlineLink'
                  ? refusal?.message
                  : form.isLinkFine || _isStartOfLink(form.onlineLink)
                  ? null
                  : strings.makePlanLinkWrong,
              onChanged: () => onChanged(form.copyWith(onlineLink: link.text)),
              hint: strings.makePlanLinkHint,
              help: strings.makePlanLinkHelp,
              limit: PlanLimits.link,
              keyboardType: TextInputType.url,
              isOneLine: true,
            ),
          ),
        ],
      ],
    );
  }

  /// Nothing is wrong yet while the first letters are typed.
  static bool _isStartOfLink(String link) =>
      'https://'.startsWith(link.trim().toLowerCase());

  Widget _areaRow(AppLocalizations strings, AppPanelColors colors) => Pressable(
    onTap: onArea,
    radius: AppRadius.medium,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
      child: Row(
        spacing: AppSpacing.small,
        children: [
          Text(
            strings.nowArea,
            style: AppTypography.title3.style(colors.onFeature),
          ),
          Expanded(
            child: Text(
              form.area?.name ?? strings.areaTitle,
              textAlign: TextAlign.end,
              style: AppTypography.headline.style(colors.onFeature),
            ),
          ),
          AppIcon(
            AppIcons.chevronDown,
            size: _chevron,
            color: colors.onFeatureSecondary,
          ),
        ],
      ),
    ),
  );
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.place,
    required this.text,
    required this.onTap,
  });

  final Place place;
  final DiscoveryText text;
  final VoidCallback onTap;

  static const _picture = 56.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.large,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
        child: Row(
          spacing: AppSpacing.smallMedium,
          children: [
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.medium),
                child: SizedBox.square(
                  dimension: _picture,
                  child: PhotoOr(
                    source: place.cover?.small,
                    builder: (context, photo, onFailed) => photo != null
                        ? Photo(photo, onFailed: onFailed)
                        : PlacePicture(category: place.category),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: AppTypography.headline.style(colors.onFeature),
                  ),
                  Text(
                    [
                      text.placeCategory(place.category),
                      ?place.address,
                    ].join(', '),
                    style: AppTypography.footnote.style(
                      colors.onFeatureSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
