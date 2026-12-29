import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_pending.dart';
import 'package:we_can/features/discovery/presentation/cover/cover_editor.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// The cover photo of a community the person looks after.
class CommunityCoverPage extends ConsumerWidget {
  const CommunityCoverPage({
    required this.communityId,
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final String communityId;
  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watchCommunity(communityId);
    if (details == null) {
      return CommunityPending(
        communityId: communityId,
        onBack: onBack,
        onSessionEnded: onSessionEnded,
      );
    }
    final strings = AppLocalizations.of(context);
    final maker = ref.read(communityMakerProvider);
    return CoverEditor(
      item: ItemRef(ItemType.community, communityId),
      name: details.item.name,
      cover: details.item.cover,
      newCover: details.newCover,
      tip: strings.communityCoverTip,
      removeBody: strings.communityCoverRemoveBody,
      onSet: (path) => maker.setCover(communityId, path: path),
      onRemove: () => maker.removeCover(communityId),
      onBack: onBack,
      onFinishProfile: onFinishProfile,
      onSessionEnded: onSessionEnded,
    );
  }
}
