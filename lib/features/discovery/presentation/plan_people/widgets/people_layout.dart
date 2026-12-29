import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_message.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/people_skeleton.dart';

/// The people of an activity: navy goes on at the top with what matters
/// most in large letters, and the list lies on a plain sheet over it.
class PeopleLayout<T> extends StatelessWidget {
  const PeopleLayout({
    required this.bar,
    required this.headline,
    required this.list,
    required this.itemBuilder,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onFinishProfile,
    this.line,
    this.faces,
    this.chips,
    this.empty,
    this.lead,
    this.button,
    super.key,
  });

  /// The way back, on navy.
  final Widget bar;

  /// Such as "2 seats left".
  final String headline;
  final String? line;
  final Widget? faces;

  /// What the list can be narrowed to, from edge to edge.
  final Widget? chips;
  final AsyncValue<PagedItems<T>> list;
  final Widget Function(BuildContext context, T item, T? before) itemBuilder;
  final Widget? empty;

  /// Said above the rows.
  final Widget? lead;

  /// The step at the lower edge.
  final ({String label, VoidCallback onTap})? button;
  final Future<void> Function() onRefresh;
  final void Function({bool again}) onLoadMore;
  final VoidCallback onFinishProfile;

  static const _maxHeadlineScale = 1.1;

  @override
  Widget build(BuildContext context) {
    final page = Theme.of(context).scaffoldBackgroundColor;
    final navy = AppPanelColors.of(context).feature;
    final button = this.button;
    final chips = this.chips;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: navy,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(bottom: false, child: bar),
            Expanded(
              child: DecoratedBox(
                // Pulling past either end shows more of the same.
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.5, 0.5],
                    colors: [navy, page],
                  ),
                ),
                child: PagedList<T>(
                  top: [SliverToBoxAdapter(child: _top(context))],
                  sheetTop: Padding(
                    padding: EdgeInsets.only(
                      top: AppSpacing.mediumLarge,
                      bottom: chips == null ? 0 : AppSpacing.medium,
                    ),
                    child: chips ?? const SizedBox(width: double.infinity),
                  ),
                  list: list,
                  itemBuilder: itemBuilder,
                  lead: lead,
                  empty: empty,
                  loading: const PeopleSkeleton(),
                  problem: (error) =>
                      PeopleProblem(error: error, onRetry: onRefresh),
                  onRefresh: onRefresh,
                  onLoadMore: onLoadMore,
                  onFinishProfile: onFinishProfile,
                ),
              ),
            ),
            if (button != null)
              ColoredBox(
                color: page,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.smallMedium,
                    ),
                    child: PageInset(
                      child: WeCanButton(
                        label: button.label,
                        onPressed: button.onTap,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _top(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final line = this.line;
    final faces = this.faces;
    return PageInset(
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.smallMedium,
          bottom: AppSpacing.medium,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: _maxHeadlineScale,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    headline,
                    style: AppTypography.day.style(colors.onFeature),
                  ),
                ),
              ),
            ),
            if (line != null)
              Text(
                line,
                style: AppTypography.callout.style(colors.onFeatureSecondary),
              ),
            if (faces != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.medium),
                child: faces,
              ),
          ],
        ),
      ),
    );
  }
}
