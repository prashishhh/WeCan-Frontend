import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/lists/list_filter.dart';

/// Words to start from, before anything is typed. They are the backend's
/// own categories, so each one can find something, and never what this or
/// another person searched for.
class SearchIdeas extends ConsumerWidget {
  const SearchIdeas({required this.onChoose, super.key});

  final ValueChanged<String> onChoose;

  static const _ofEach = 2;
  static const _maxScale = 1.4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ideas = {
      for (final type in const [
        ItemType.place,
        ItemType.community,
        ItemType.opportunity,
      ])
        for (final category
            in (ref.watch(listCategoriesProvider(type)).value ??
                    const <Choice>[])
                .take(_ofEach))
          category.name,
    };
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxScale,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        children: [
          for (final idea in ideas)
            Pressable(
              onTap: () => onChoose(idea),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTapTarget,
                ),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
                child: Text(
                  idea,
                  style: AppTypography.title1
                      .withWeight(FontWeight.w700)
                      .style(Theme.of(context).colorScheme.onSurface),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
