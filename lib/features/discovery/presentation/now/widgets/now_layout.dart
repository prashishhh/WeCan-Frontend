import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// A full page of WE CAN NOW: midnight blue in light and dark mode, buttons
/// at the lower edge, and the rest in the middle. What does not fit scrolls;
/// the buttons stay.
class NowLayout extends StatelessWidget {
  const NowLayout({
    required this.children,
    required this.actions,
    required this.onClose,
    this.onMore,
    super.key,
  });

  /// Spread over the height of the page. Each one sets its own side
  /// margins with [NowInset], so a row can reach the edges.
  final List<Widget> children;

  /// The main button comes first. On a short phone or with large text it
  /// alone stays at the edge, and the others follow the content.
  final List<Widget> actions;
  final VoidCallback onClose;

  /// Report and block. Null on the person's own pages.
  final VoidCallback? onMore;

  static const _shortPhone = 620.0;
  static const _largeText = 1.3;

  /// The ring takes most of the width, and less on a short phone.
  static double ringSize(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return (size.height * 0.32).clamp(168.0, size.width * 0.68 + 1);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final onMore = this.onMore;
    final isTight =
        MediaQuery.sizeOf(context).height < _shortPhone ||
        MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    final pinned = isTight ? actions.take(1).toList() : actions;
    final following = isTight ? actions.skip(1).toList() : const <Widget>[];
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppPanelColors.of(context).midnight,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.extraSmall,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: AppSpacing.extraSmall,
                  children: [
                    if (onMore != null)
                      RoundIconButton(
                        icon: AppIcons.more,
                        label: strings.itemMore,
                        onPhoto: true,
                        onTap: onMore,
                      ),
                    RoundIconButton(
                      icon: AppIcons.close,
                      label: strings.close,
                      onPhoto: true,
                      onTap: onClose,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        spacing: AppSpacing.medium,
                        children: [
                          ...children,
                          if (following.isNotEmpty)
                            NowInset(child: _Actions(following)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.medium,
                ),
                child: NowInset(child: _Actions(pinned)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions(this.actions);

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.small,
    children: actions,
  );
}

/// The side margins of [NowLayout], with a readable width on a tablet.
class NowInset extends StatelessWidget {
  const NowInset({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
        child: child,
      ),
    ),
  );
}
