import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/brand/dancing_wordmark.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/top_fade.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';

/// The top of the home page: the WeCan lettering, the buttons for saved
/// items, notifications and the profile, and the area with a way to change
/// it.
///
/// It slides away when the page scrolls down and returns on the way up. Its
/// lower edge fades, so it never draws a line over the page.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    required this.data,
    required this.text,
    required this.onChangeArea,
    required this.onOpen,
    super.key,
  });

  final HomeData data;
  final DiscoveryText text;
  final VoidCallback onChangeArea;
  final ValueChanged<HomeDestination> onOpen;

  /// The words stop growing here, so the buttons keep their room. The rest
  /// of the page follows the phone's text size without a limit.
  static const _maxTextScale = 1.3;

  /// The backend stops counting unread notifications here.
  static const _manyUnread = 100;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strings = text.strings;
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _maxTextScale);
    final height =
        AppSpacing.minTapTarget +
        math.max(
          AppSpacing.minTapTarget,
          scaler.scale(AppTypography.headline.lineHeight) +
              AppSpacing.smallMedium,
        );
    final unread = data.home.unread;
    final shown = unread >= _manyUnread ? strings.homeUnreadMany : '$unread';
    return SliverAppBar(
      floating: true,
      snap: true,
      automaticallyImplyLeading: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      // Without it the bar would guess the clock's colour from its own.
      systemOverlayStyle: AppTheme.systemOverlayOf(context),
      flexibleSpace: Column(
        children: [
          Expanded(
            child: ColoredBox(
              color: scheme.surface,
              child: const SizedBox.expand(),
            ),
          ),
          const FadeEdge(height: AppSpacing.smallMedium),
        ],
      ),
      toolbarHeight: height,
      titleSpacing: 0,
      title: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: Container(
          height: height,
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.screenEdge,
            end: AppSpacing.medium,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DancingWordmark(
                    semanticLabel: strings.appName,
                    // Fresh data after a pull to refresh.
                    occasion: data.home,
                  ),
                  const Spacer(),
                  RoundIconButton(
                    icon: AppIcons.bookmark,
                    label: strings.homeSaved,
                    onTap: () => onOpen(const SavedDestination()),
                  ),
                  RoundIconButton(
                    icon: AppIcons.bell,
                    label: strings.homeNotifications(unread, shown),
                    badge: unread == 0 ? null : shown,
                    onTap: () => onOpen(const NotificationsDestination()),
                  ),
                  Pressable(
                    onTap: () => onOpen(const ProfileDestination()),
                    label: strings.homeProfile,
                    radius: AppSpacing.minTapTarget,
                    child: SizedBox.square(
                      dimension: AppSpacing.minTapTarget,
                      child: Center(
                        child: Avatar(
                          photo: data.ownPhoto,
                          size: RoundIconButton.diameter,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(child: _area(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _area(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    final area = data.home.area?.name ?? text.strings.homeAllNepal;
    return Pressable(
      onTap: onChangeArea,
      label: text.strings.homeArea(area),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.extraSmall,
          children: [
            Flexible(
              child: Text(
                area,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headline.style(scheme.onSurface),
              ),
            ),
            AppIcon(AppIcons.chevronDown, size: 16, color: colors.secondary),
          ],
        ),
      ),
    );
  }
}
