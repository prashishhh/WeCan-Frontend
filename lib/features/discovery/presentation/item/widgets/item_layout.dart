import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';

/// The page of one thing: navy, with its photo fading in from the top. The
/// same in light and dark mode.
///
/// Short content stands above the button at the lower edge, or in the
/// middle without a photo. Long content scrolls, and the button stays.
class ItemLayout extends StatelessWidget {
  const ItemLayout({
    required this.toolbar,
    required this.content,
    required this.actions,
    this.photo,
    this.photoAlignment = Alignment.center,
    this.onPhotoFailed,
    super.key,
  });

  final String? photo;
  final Alignment photoAlignment;
  final VoidCallback? onPhotoFailed;
  final Widget toolbar;
  final Widget content;

  /// The button and what stands under it.
  final Widget actions;

  static const _photoShare = 0.64;

  /// The part of the photo that stays free of words.
  static const _clearShare = 0.72;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: AppPanelColors.of(context).feature,
        child: photo == null ? _plain() : _onPhoto(context, photo),
      ),
    );
  }

  Widget _plain() => SafeArea(
    child: Column(
      children: [
        toolbar,
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: SingleChildScrollView(child: _inset(content))),
              _inset(actions),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _onPhoto(BuildContext context, String photo) {
    final colors = AppPanelColors.of(context);
    // A whole number, so no hairline shows where the photo ends.
    final height = (MediaQuery.sizeOf(context).height * _photoShare)
        .roundToDouble();
    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: height,
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.4, 0.8, 1],
                              colors: [
                                colors.feature.withValues(alpha: 0),
                                colors.feature.withValues(alpha: 0.84),
                                colors.feature,
                              ],
                            ),
                          ),
                          child: Photo(
                            photo,
                            alignment: photoAlignment,
                            onFailed: onPhotoFailed,
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            SizedBox(height: height * _clearShare),
                            _inset(content),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(top: false, child: _inset(actions)),
          ],
        ),
        // Keeps the clock and the buttons readable on a bright photo.
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  colors.photoShade.withValues(alpha: 0.45),
                  colors.photoShade.withValues(alpha: 0),
                ],
              ),
            ),
            child: const SizedBox(height: 90, width: double.infinity),
          ),
        ),
        SafeArea(child: toolbar),
      ],
    );
  }

  Widget _inset(Widget child) => Center(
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
