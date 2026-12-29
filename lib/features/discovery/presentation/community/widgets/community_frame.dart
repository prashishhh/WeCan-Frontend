import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/sliver_fill_rest.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/design_system/widgets/media/top_shade.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';

/// The page of a community: its cover at the top, or navy without one, and
/// a list on a plain sheet that slides over it. What stands at the lower
/// edge stays there.
class CommunityFrame extends StatelessWidget {
  const CommunityFrame({
    required this.cover,
    required this.toolbar,
    required this.list,
    this.bottom = const [],
    super.key,
  });

  final PhotoLinks? cover;
  final PlanToolbar toolbar;

  /// Builds the list. It starts with the given room for the picture and
  /// brings its own sheet.
  final Widget Function(Widget room) list;

  /// Each one fills the width.
  final List<Widget> bottom;

  /// The part of the page that the cover takes, and how much of that lies
  /// behind the sheet.
  static const _coverShare = 0.36;
  static const _covered = 28.0;
  static const _withoutCover = 84.0;

  @override
  Widget build(BuildContext context) => PhotoOr(
    source: cover?.large,
    builder: (context, photo, onFailed) => _page(context, photo, onFailed),
  );

  Widget _page(BuildContext context, String? photo, VoidCallback onFailed) {
    final page = Theme.of(context).scaffoldBackgroundColor;
    final toolbarEnd = MediaQuery.paddingOf(context).top + PlanToolbar.height;
    final height = (MediaQuery.sizeOf(context).height * _coverShare)
        .roundToDouble();
    final room = photo == null
        ? _withoutCover
        : math.max(_withoutCover, height - _covered - toolbarEnd);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarIconBrightness: AppTheme.systemOverlayOf(context)
            .systemNavigationBarIconBrightness,
      ),
      child: Scaffold(
        backgroundColor: AppPanelColors.of(context).feature,
        body: Stack(
          children: [
            if (photo != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: toolbarEnd + room + _covered,
                child: TopShade(
                  child: Photo(
                    photo,
                    preview: cover?.small,
                    onFailed: onFailed,
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: toolbarEnd),
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.extraLarge),
                    ),
                    child: DecoratedBox(
                      // Pulled past the end, the page goes on, and not the
                      // picture.
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [_seam, _seam],
                          colors: [page.withValues(alpha: 0), page],
                        ),
                      ),
                      child: list(
                        SliverToBoxAdapter(child: SizedBox(height: room)),
                      ),
                    ),
                  ),
                ),
                if (bottom.isNotEmpty) CommunityEdge(children: bottom),
              ],
            ),
            SafeArea(bottom: false, child: toolbar),
          ],
        ),
      ),
    );
  }

  /// Below the picture, whatever the size of the phone.
  static const _seam = 0.6;
}

/// The plain sheet over the picture, for words that are not a list. It
/// reaches the lower edge.
class CommunitySheet extends StatelessWidget {
  const CommunitySheet({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedSliver(
    decoration: BoxDecoration(
      color: Theme.of(context).scaffoldBackgroundColor,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.extraLarge),
      ),
    ),
    sliver: SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.large),
          sliver: SliverToBoxAdapter(child: child),
        ),
        const SliverFillRest(),
      ],
    ),
  );
}

/// The lower edge of a page: a sentence, a field or buttons.
class CommunityEdge extends StatelessWidget {
  const CommunityEdge({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.smallMedium),
        child: PageInset(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.small,
            children: children,
          ),
        ),
      ),
    ),
  );
}

/// How the person stands with a community, above the buttons.
class EdgeNote extends StatelessWidget {
  const EdgeNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppTypography.subheadline.style(
      AppPanelColors.of(context).secondary,
    ),
  );
}
