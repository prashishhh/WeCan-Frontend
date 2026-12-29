import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_colors.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_day.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_tag.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Whose face or which picture leads the page of a plan.
sealed class PlanPicture {
  const PlanPicture();
}

/// The host of an activity.
final class HostPicture extends PlanPicture {
  const HostPicture({required this.name, required this.photo});

  final String name;
  final String? photo;
}

/// The cover of an event, or its category in large words without one.
final class CoverPicture extends PlanPicture {
  const CoverPicture({required this.cover, required this.category});

  final PhotoLinks? cover;
  final String category;
}

/// The page of an activity or event, whoever looks at it. Its day and time
/// lead in the largest letters.
///
/// An activity stands on navy with the face of its host. An event has its
/// cover at the top and a plain page over the lower part of it. What does
/// not fit scrolls, and the buttons stay.
class PlanLook extends StatelessWidget {
  const PlanLook({
    required this.picture,
    required this.startsAt,
    required this.title,
    required this.text,
    required this.toolbar,
    required this.children,
    required this.buttons,
    this.tag,
    super.key,
  });

  final PlanPicture picture;
  final DateTime startsAt;
  final String title;
  final DiscoveryText text;
  final PlanToolbar toolbar;

  /// How the person stands with it.
  final String? tag;

  /// What follows the title.
  final List<Widget> children;

  /// The main step first. Each one fills the width.
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => switch (picture) {
    final HostPicture host => _onNavy(context, host),
    final CoverPicture cover => PhotoOr(
      source: cover.cover?.large,
      builder: (context, photo, onFailed) =>
          _onPage(context, cover, photo, onFailed),
    ),
  };

  static const _face = 104.0;

  Widget _onNavy(BuildContext context, HostPicture host) {
    final colors = AppPanelColors.of(context);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.feature,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              toolbar,
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      // The time stands at the top and the words above the
                      // buttons, with whatever room is left between them.
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          PageInset(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.large,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: AppSpacing.smallMedium,
                                children: [
                                  Expanded(
                                    child: PlanDay(
                                      day: text.bigDay(startsAt),
                                      time: text.time(startsAt),
                                      dayColor: colors.onFeatureSecondary,
                                      timeColor: colors.onFeature,
                                    ),
                                  ),
                                  LetterFace(
                                    photo: host.photo,
                                    name: host.name,
                                    size: _face,
                                    isOnNavy: true,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          PageInset(child: _words(context, PlanType.activity)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _buttons(),
            ],
          ),
        ),
      ),
    );
  }

  /// The part of the page that the cover takes, and how much of that lies
  /// behind the words.
  static const _coverShare = 0.39;
  static const _covered = 52.0;
  static const _withoutCover = 124.0;

  Widget _onPage(
    BuildContext context,
    CoverPicture cover,
    String? photo,
    VoidCallback onFailed,
  ) {
    final colors = AppPanelColors.of(context);
    final page = Theme.of(context).scaffoldBackgroundColor;
    final top = MediaQuery.paddingOf(context).top + PlanToolbar.height;
    final height = (MediaQuery.sizeOf(context).height * _coverShare)
        .roundToDouble();
    final gap = photo != null
        ? math.max(0.0, height - _covered - top)
        : _withoutCover;
    const corners = BorderRadius.vertical(
      top: Radius.circular(AppRadius.extraLarge),
    );
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarIconBrightness: AppTheme.systemOverlayOf(context)
            .systemNavigationBarIconBrightness,
      ),
      child: Scaffold(
        backgroundColor: page,
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: height,
              child: ColoredBox(
                color: colors.feature,
                child: photo != null
                    ? _Cover(
                        photo: photo,
                        preview: cover.cover?.small,
                        onFailed: onFailed,
                      )
                    : null,
              ),
            ),
            if (photo == null && cover.category.isNotEmpty)
              Positioned(
                top: top + AppSpacing.mediumLarge,
                left: 0,
                right: 0,
                child: PageInset(child: _CategoryWord(cover.category)),
              ),
            Column(
              children: [
                SizedBox(height: top),
                Expanded(
                  // The words end at a round edge below the toolbar, as
                  // they began.
                  child: ClipRRect(
                    borderRadius: corners,
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        child: Column(
                          children: [
                            SizedBox(height: gap),
                            Container(
                              width: double.infinity,
                              constraints: BoxConstraints(
                                minHeight: math.max(0, box.maxHeight - gap),
                              ),
                              padding: const EdgeInsets.only(
                                top: AppSpacing.mediumLarge,
                              ),
                              decoration: BoxDecoration(
                                color: page,
                                borderRadius: corners,
                              ),
                              child: Align(
                                alignment: Alignment.topCenter,
                                heightFactor: 1,
                                child: PageInset(
                                  child: _words(context, PlanType.event),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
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

  static const _maxTitleScale = 1.4;

  Widget _words(BuildContext context, PlanType type) {
    final colors = PlanColors.of(context, type);
    final tag = this.tag;
    final isActivity = type == PlanType.activity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tag != null) ...[
          PlanTag(tag, isOnNavy: isActivity),
          const SizedBox(height: AppSpacing.smallMedium),
        ],
        if (!isActivity) ...[
          PlanDay(
            day: text.bigDay(startsAt),
            time: text.time(startsAt),
            dayColor: colors.quiet,
            timeColor: colors.link,
          ),
          const SizedBox(height: AppSpacing.smallMedium),
        ],
        Semantics(
          header: true,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxTitleScale,
            child: Text(
              title,
              style:
                  (isActivity
                          ? AppTypography.display
                          : AppTypography.title1.withWeight(FontWeight.w700))
                      .style(colors.words),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        ...children,
      ],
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
              spacing: AppSpacing.small,
              children: buttons,
            ),
          ),
        );
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.photo,
    required this.preview,
    required this.onFailed,
  });

  final String photo;
  final String? preview;
  final VoidCallback onFailed;

  @override
  Widget build(BuildContext context) {
    final shade = AppPanelColors.of(context).photoShade;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      // Keeps the clock of the phone readable on a bright picture.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [shade.withValues(alpha: 0.45), shade.withValues(alpha: 0)],
        ),
      ),
      child: Photo(photo, preview: preview, onFailed: onFailed),
    );
  }
}

/// Stands in for a missing cover. It gets smaller to stay on one line.
class _CategoryWord extends StatelessWidget {
  const _CategoryWord(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        name,
        textScaler: TextScaler.noScaling,
        style: AppTypography.day.style(AppPanelColors.of(context).onFeature),
      ),
    ),
  );
}
