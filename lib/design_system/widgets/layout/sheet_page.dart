import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// A page whose upper part is a picture or navy, with a sheet in the page's
/// own colour over the lower part of it. The sheet scrolls up over the top
/// and ends below the toolbar at a round edge; the buttons stay.
class SheetPage extends StatelessWidget {
  const SheetPage({
    required this.toolbar,
    required this.toolbarHeight,
    required this.top,
    required this.child,
    this.background,
    this.backgroundHeight = 0,
    this.buttons = const [],
    super.key,
  });

  /// Round buttons for a dark ground.
  final Widget toolbar;
  final double toolbarHeight;

  /// What lies above the sheet and scrolls with it: words on navy, or empty
  /// space where the picture shows.
  final Widget top;

  /// The picture behind everything. Navy without one.
  final Widget? background;
  final double backgroundHeight;

  /// The words on the sheet, without side margins of the sheet's own.
  final Widget child;

  /// The main step first. Each one fills the width.
  final List<Widget> buttons;

  /// The height of a phone, measured in the person's own letters, below
  /// which the buttons no longer stay.
  static const _leastHeight = 320.0;

  @override
  Widget build(BuildContext context) {
    final navy = AppPanelColors.of(context).feature;
    final page = Theme.of(context).scaffoldBackgroundColor;
    final background = this.background;
    // Large letters on a small phone would leave no room for the words, so
    // the buttons scroll with them there.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final buttonsScroll =
        MediaQuery.sizeOf(context).height / textScale < _leastHeight;
    const corners = BorderRadius.vertical(
      top: Radius.circular(AppRadius.extraLarge),
    );
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarIconBrightness: AppTheme.systemOverlayOf(context)
            .systemNavigationBarIconBrightness,
      ),
      child: Scaffold(
        backgroundColor: navy,
        body: Stack(
          children: [
            if (background != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: backgroundHeight,
                child: background,
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: MediaQuery.paddingOf(context).top + toolbarHeight,
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: corners,
                    child: CustomScrollView(
                      // Pulled further, the navy below would show.
                      physics: const ClampingScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(child: top),
                        DecoratedSliver(
                          decoration: BoxDecoration(
                            color: page,
                            borderRadius: corners,
                          ),
                          sliver: SliverMainAxisGroup(
                            slivers: [
                              SliverPadding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.mediumLarge,
                                ),
                                sliver: SliverToBoxAdapter(child: child),
                              ),
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: buttonsScroll
                                    ? SafeArea(top: false, child: _buttons())
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!buttonsScroll)
                  ColoredBox(
                    color: page,
                    child: SafeArea(top: false, child: _buttons()),
                  ),
              ],
            ),
            SafeArea(bottom: false, child: toolbar),
          ],
        ),
      ),
    );
  }

  Widget _buttons() => buttons.isEmpty
      ? const SizedBox(height: AppSpacing.medium)
      : PageInset(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.smallMedium,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.small,
              children: buttons,
            ),
          ),
        );
}
