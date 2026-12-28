import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/inputs/we_can_text_field.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/presentation/area/area_search_controller.dart';

/// What was chosen in the area picker. A null [area] is the person's own.
typedef AreaChoice = ({Area? area});

/// Asks which city or municipality to look at. Returns null when closed
/// without a choice.
///
/// The area is chosen by name only; the app never asks where the phone is.
/// [isAway] offers the way back to the person's own area.
Future<AreaChoice?> showAreaPicker(
  BuildContext context, {
  required bool isAway,
}) => showModalBottomSheet<AreaChoice>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppPanelColors.of(context).sheet,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(AppRadius.extraLarge),
    ),
  ),
  builder: (context) => AreaPicker(isAway: isAway),
);

class AreaPicker extends ConsumerStatefulWidget {
  const AreaPicker({required this.isAway, super.key});

  final bool isAway;

  @override
  ConsumerState<AreaPicker> createState() => _AreaPickerState();
}

class _AreaPickerState extends ConsumerState<AreaPicker> {
  static const _longestQuery = 50;

  var _query = '';

  void _choose(Area? area) =>
      Navigator.of(context).pop<AreaChoice>((area: area));

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: FractionallySizedBox(
        heightFactor: 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenEdge,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      strings.areaTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  WeCanTextField(
                    label: strings.areaSearchLabel,
                    hint: strings.areaSearchHint,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.search,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(_longestQuery),
                    ],
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: AppSpacing.small),
                ],
              ),
            ),
            Expanded(child: _results(strings)),
          ],
        ),
      ),
    );
  }

  Widget _results(AppLocalizations strings) {
    final areas = ref.watch(areaSearchProvider(_query));
    return switch (areas) {
      AsyncData(:final value?) when value.isEmpty => _Note(strings.areaNone),
      AsyncData(:final value?) => ListView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: value.length,
        itemBuilder: (context, index) {
          final area = value[index];
          return _AreaRow(
            key: ValueKey(area.code),
            name: area.name,
            detail: area.district,
            onTap: () => _choose(area),
          );
        },
      ),
      AsyncError() => _Note(strings.areaFailed),
      AsyncData() when widget.isAway => Align(
        alignment: Alignment.topCenter,
        child: _AreaRow(name: strings.areaYours, onTap: () => _choose(null)),
      ),
      AsyncData() => const SizedBox.shrink(),
      _ => const Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.large),
          child: CircularProgressIndicator.adaptive(),
        ),
      ),
    };
  }
}

class _AreaRow extends StatelessWidget {
  const _AreaRow({
    required this.name,
    required this.onTap,
    this.detail,
    super.key,
  });

  final String name;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    return Pressable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenEdge,
          vertical: AppSpacing.smallMedium,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: AppTypography.headline.style(
                Theme.of(context).colorScheme.onSurface,
              ),
            ),
            if (detail != null)
              Text(
                detail,
                style: AppTypography.subheadline.style(
                  AppPanelColors.of(context).secondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.screenEdge),
    child: Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: AppTypography.callout.style(
          AppPanelColors.of(context).secondary,
        ),
      ),
    ),
  );
}
