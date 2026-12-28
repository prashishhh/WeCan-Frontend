import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';

/// The place of the messages while a chat loads.
class ChatSkeleton extends StatelessWidget {
  const ChatSkeleton({super.key});

  static const _height = 44.0;
  static const _bubbles = [
    (width: 220.0, isMine: false),
    (width: 160.0, isMine: true),
    (width: 200.0, isMine: false),
  ];

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppSpacing.screenEdge),
    child: Skeleton(
      label: AppLocalizations.of(context).homeLoading,
      child: Column(
        spacing: AppSpacing.small,
        children: [
          for (final one in _bubbles)
            Align(
              alignment: one.isMine
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              child: SkeletonBox(
                width: one.width,
                height: _height,
                radius: AppRadius.card,
              ),
            ),
        ],
      ),
    ),
  );
}
