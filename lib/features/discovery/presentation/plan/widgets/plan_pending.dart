import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/item/item_controller.dart';
import 'package:we_can/features/discovery/presentation/item/widgets/item_problem.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_colors.dart';

extension OpenedPlan on WidgetRef {
  /// The details of [plan] for a page behind its own page. Mostly they are
  /// there at once, because that page lies below. Null until then: a
  /// [PlanPending] stands in for the page.
  T? watchPlan<T extends ItemDetails>(ItemRef plan) =>
      switch (watch(itemControllerProvider(plan)).value?.details) {
        final T details => details,
        _ => null,
      };
}

/// Stands in for a page behind the page of a plan that was opened by its
/// address, until the plan has loaded. Says so when it does not.
class PlanPending extends ConsumerWidget {
  const PlanPending({
    required this.plan,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final ItemRef plan;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = itemControllerProvider(plan);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final state = ref.watch(provider);
    final error = state.error;
    if (error != null && !state.isLoading) {
      return ItemProblem(
        failure: error is AppException ? error.failure : AppFailure.unexpected,
        onRetry: () => ref.invalidate(provider),
        onClose: onBack,
      );
    }
    final colors = PlanColors.of(
      context,
      PlanType.of(plan.type) ?? PlanType.event,
    );
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            PageBar(title: '', onBack: onBack, onPanel: colors.isOnNavy),
            Expanded(child: ItemLoading(color: colors.words)),
          ],
        ),
      ),
    );
  }
}
