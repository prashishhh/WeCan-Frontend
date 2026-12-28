import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/inputs/search_field.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/search_repository.dart';
import 'package:we_can/features/discovery/domain/search_results.dart';
import 'package:we_can/features/discovery/presentation/area/area_button.dart';
import 'package:we_can/features/discovery/presentation/area/chosen_area.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/paged/load_problem.dart';
import 'package:we_can/features/discovery/presentation/search/search_controller.dart';
import 'package:we_can/features/discovery/presentation/search/widgets/search_ideas.dart';
import 'package:we_can/features/discovery/presentation/search/widgets/search_nothing.dart';
import 'package:we_can/features/discovery/presentation/search/widgets/search_sections.dart';

/// Searches plans, communities, places and opportunities while the person
/// types. Before that it offers a few categories.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _text = TextEditingController();

  SearchRequestController get _request =>
      ref.read(searchRequestProvider.notifier);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _searchFor(String idea) {
    _text.value = TextEditingValue(
      text: idea,
      selection: TextSelection.collapsed(offset: idea.length),
    );
    _request.type(idea);
  }

  Future<void> _chooseArea() async {
    await chooseArea(context, ref);
    // The picker names an area, so the search follows it again.
    if (mounted) _request.lookEverywhere(isEverywhere: false);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final request = ref.watch(searchRequestProvider);
    final area = ref.watch(searchAreaProvider);
    final results = ref.watch(searchResultsProvider);
    ref.listen(searchResultsProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.medium,
                AppSpacing.extraSmall,
                AppSpacing.screenEdge,
                AppSpacing.small,
              ),
              child: Row(
                spacing: AppSpacing.small,
                children: [
                  RoundIconButton(
                    icon: AppIcons.back,
                    label: strings.backLabel,
                    onTap: widget.onBack,
                  ),
                  Expanded(
                    child: SearchField(
                      controller: _text,
                      label: strings.homeSearchLabel,
                      hint: strings.homeSearch,
                      clearLabel: strings.searchClear,
                      longest: SearchRepository.longestText,
                      onChanged: _request.type,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenEdge,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTapTarget,
                ),
                child: area.hasValue
                    ? AreaButton(
                        area: area.value,
                        size: AreaButtonSize.line,
                        onTap: _chooseArea,
                      )
                    : null,
              ),
            ),
            Expanded(child: _content(strings, request, results)),
          ],
        ),
      ),
    );
  }

  Widget _content(
    AppLocalizations strings,
    SearchRequest request,
    AsyncValue<SearchResults?> results,
  ) {
    if (!SearchRepository.canSearch(request.text)) {
      return SearchIdeas(onChoose: _searchFor);
    }
    if (results.hasError && !results.isLoading) {
      return LoadProblem(
        error: results.error,
        onRetry: () => ref
          ..invalidate(searchAreaProvider)
          ..invalidate(searchResultsProvider),
        onFinishProfile: () => widget.onOpen(const FinishProfileDestination()),
      );
    }
    final found = results.value;
    if (found == null) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: strings.homeLoading),
      );
    }
    if (found.isEmpty) {
      // While the next search runs, the old "nothing" may be wrong.
      return results.isLoading
          ? const SizedBox.shrink()
          : SearchNothing(
              text: request.text,
              onLookEverywhere: request.isEverywhere
                  ? null
                  : () => _request.lookEverywhere(isEverywhere: true),
            );
    }
    return SearchSections(
      results: found,
      onOpen: (item) => widget.onOpen(ItemDestination(item)),
      onSeeAll: (section) => widget.onOpen(
        SearchListDestination(
          section,
          text: request.text,
          area: ref.read(searchAreaProvider).value,
        ),
      ),
    );
  }
}
