import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/features/discovery/domain/person_profile.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// Somebody's photos as large as the screen allows, each with a way to
/// report it. They cannot be saved or shared from here.
class PersonPhotosPage extends ConsumerStatefulWidget {
  const PersonPhotosPage({
    required this.name,
    required this.photos,
    required this.first,
    required this.onSessionEnded,
    super.key,
  });

  final String name;
  final List<PersonPhoto> photos;

  /// The one that shows first.
  final int first;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<PersonPhotosPage> createState() => _PersonPhotosPageState();
}

class _PersonPhotosPageState extends ConsumerState<PersonPhotosPage>
    with ActionRunner, PersonSafety {
  late final _pages = PageController(initialPage: widget.first);
  late var _shown = widget.first;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  /// Reporting needs no finished profile, and nothing here goes out of
  /// date.
  @override
  void finishProfile() {}

  @override
  Future<void> reload() async {}

  @override
  void afterBlock(String userId) {}

  void _report() => reportPerson(
    (reason) => ref
        .read(safetyRepositoryProvider)
        .reportPhoto(widget.photos[_shown].id, reason),
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = AppPanelColors.of(context);
    final count = strings.meetPhotoCount(_shown + 1, widget.photos.length);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        // Black in light mode too, so only the picture has colour.
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.extraSmall,
                ),
                child: Row(
                  children: [
                    RoundIconButton(
                      icon: AppIcons.close,
                      label: strings.close,
                      onPhoto: true,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          widget.photos.length < 2 ? '' : count,
                          textAlign: TextAlign.center,
                          style: AppTypography.subheadline
                              .withWeight(FontWeight.w600)
                              .style(colors.onFeature),
                        ),
                      ),
                    ),
                    // Keeps the number in the middle.
                    const SizedBox(width: AppSpacing.minTapTarget),
                  ],
                ),
              ),
              Expanded(
                child: Semantics(
                  label: strings.meetPhotos(widget.name),
                  image: true,
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: widget.photos.length,
                    onPageChanged: (index) => setState(() => _shown = index),
                    itemBuilder: (context, index) => InteractiveViewer(
                      child: Photo(
                        widget.photos[index].links.large,
                        preview: widget.photos[index].links.small,
                        isWhole: true,
                      ),
                    ),
                  ),
                ),
              ),
              WeCanButton(
                label: strings.meetReportPhoto,
                kind: WeCanButtonKind.onFeatureText,
                onPressed: isBusy ? null : _report,
              ),
              const SizedBox(height: AppSpacing.small),
            ],
          ),
        ),
      ),
    );
  }
}
