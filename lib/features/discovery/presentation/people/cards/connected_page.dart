import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/feature_words.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Tells that two people are connected now, with a hello as the next step.
class ConnectedPage extends ConsumerWidget {
  const ConnectedPage({
    required this.news,
    required this.onSayHello,
    required this.onClose,
    super.key,
  });

  final ConnectedDestination news;
  final VoidCallback onSayHello;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final shared = news.shared;
    final own = ref.watch(
      homeControllerProvider.select((home) => home.value?.ownPhoto),
    );
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppPanelColors.of(context).feature,
        body: SafeArea(
          child: LayoutBuilder(
            // Large text on a small phone scrolls.
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TwoFaces(
                      own: own,
                      photo: news.photo,
                      name: news.name,
                      you: strings.planHostYou,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FeatureWords(
                          first: strings.meetYouAnd(news.name),
                          second: strings.meetAreConnected,
                          message: shared == null
                              ? strings.meetChatOpen
                              : strings.meetBothBody(shared),
                        ),
                        PageInset(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.extraSmall,
                            children: [
                              WeCanButton(
                                label: strings.meetSayHello,
                                kind: WeCanButtonKind.onFeature,
                                onPressed: onSayHello,
                              ),
                              WeCanButton(
                                label: shared == null
                                    ? strings.meetLater
                                    : strings.meetKeepLooking,
                                kind: WeCanButtonKind.onFeatureText,
                                onPressed: onClose,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Both faces, side by side and a little over each other.
class _TwoFaces extends StatelessWidget {
  const _TwoFaces({
    required this.own,
    required this.photo,
    required this.name,
    required this.you,
  });

  final String? own;
  final String? photo;
  final String name;
  final String you;

  static const _face = 150.0;
  static const _width = 270.0;
  static const _edge = 5.0;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: _width,
      height: _face + _edge * 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            child: LetterFace(
              photo: own,
              name: you,
              size: _face,
              isOnNavy: true,
            ),
          ),
          Positioned(
            right: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppPanelColors.of(context).feature,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(_edge),
                child: LetterFace(
                  photo: photo,
                  name: name,
                  size: _face,
                  isOnNavy: true,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
