import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/inputs/search_field.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/presentation/area/area_search_controller.dart';

/// Finds a city or municipality by its name. The app never asks where the
/// phone is.
class CitySearch extends ConsumerStatefulWidget {
  const CitySearch({required this.chosen, required this.onChanged, super.key});

  final Area? chosen;
  final ValueChanged<Area> onChanged;

  @override
  ConsumerState<CitySearch> createState() => _CitySearchState();
}

class _CitySearchState extends ConsumerState<CitySearch> {
  static const _longestQuery = 50;

  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final chosen = widget.chosen;
    final found = ref.watch(areaSearchProvider(_query.text));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageInset(
          child: SearchField(
            controller: _query,
            label: strings.areaSearchLabel,
            hint: strings.areaSearchLabel,
            clearLabel: strings.searchClear,
            longest: _longestQuery,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        ...switch (found) {
          AsyncData(value: final areas?) when areas.isEmpty => [
            PageInset(child: AskHint(strings.areaNone, tone: HintTone.strong)),
          ],
          AsyncData(value: final areas?) => [
            for (final area in areas)
              _City(
                area: area,
                isChosen: area == chosen,
                onTap: () => widget.onChanged(area),
              ),
          ],
          AsyncError() => [
            PageInset(
              child: AskHint(strings.areaFailed, tone: HintTone.strong),
            ),
          ],
          AsyncLoading() => const [
            Center(child: CircularProgressIndicator.adaptive()),
          ],
          _ => [
            if (chosen != null)
              _City(area: chosen, isChosen: true, onTap: () {}),
          ],
        },
      ],
    );
  }
}

class _City extends StatelessWidget {
  const _City({
    required this.area,
    required this.isChosen,
    required this.onTap,
  });

  final Area area;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final province = area.province;
    return Pressable(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      selected: isChosen,
      child: PageInset(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
          child: Row(
            spacing: AppSpacing.small,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      area.name,
                      style: AppTypography.title2.style(
                        isChosen ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                    Text(
                      province == null
                          ? area.district
                          : AppLocalizations.of(context)
                                .profileAreaDetail(area.district, province),
                      style: AppTypography.subheadline.style(
                        AppPanelColors.of(context).secondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isChosen) AppIcon(AppIcons.check, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
