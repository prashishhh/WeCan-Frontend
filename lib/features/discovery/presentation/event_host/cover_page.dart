import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/cover/cover_editor.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_pending.dart';

/// The cover photo of the person's own event.
class CoverPage extends ConsumerWidget {
  const CoverPage({
    required this.plan,
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final ItemRef plan;
  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watchPlan<EventDetails>(plan);
    if (details == null) {
      return PlanPending(
        plan: plan,
        onBack: onBack,
        onSessionEnded: onSessionEnded,
      );
    }
    final strings = AppLocalizations.of(context);
    final host = ref.read(planHostProvider);
    return CoverEditor(
      item: plan,
      name: details.item.title,
      cover: details.item.cover,
      newCover: details.newCover,
      tip: strings.coverBody,
      removeBody: strings.coverRemoveBody,
      onSet: (path) => host.setCover(plan.id, path: path),
      onRemove: () => host.removeCover(plan.id),
      onBack: onBack,
      onFinishProfile: onFinishProfile,
      onSessionEnded: onSessionEnded,
    );
  }
}
