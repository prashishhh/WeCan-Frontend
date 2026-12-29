import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/community/community_words.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_pending.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/plan_people/widgets/person_row.dart';

/// What a community is about, its rules and who looks after it.
class CommunityAboutPage extends ConsumerWidget {
  const CommunityAboutPage({
    required this.communityId,
    required this.onOpen,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final String communityId;
  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onBack;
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
    final scheme = Theme.of(context).colorScheme;
    final owner = details.owner;
    final username = owner?.username;
    Widget words(String text) =>
        Text(text, style: AppTypography.body.style(scheme.onSurface));
    return AskPage(
      isStep: true,
      onBack: onBack,
      title: strings.communityAbout,
      children: [
        PageInset(child: words(details.description)),
        for (final (title, child) in [
          if (details.rules.isNotEmpty)
            (strings.communityRules, words(details.rules)),
          (
            strings.communityOwner,
            owner == null
                ? words(strings.communityNoOwner)
                : PersonRow(
                    name: owner.isYou ? strings.planHostYou : owner.name,
                    line: username == null ? '' : '@$username',
                    photo: owner.photo?.small,
                    onTap: owner.isYou || username == null
                        ? null
                        : () => onOpen(
                            RefDestination(
                              ItemRef(ItemType.person, owner.userId),
                            ),
                          ),
                  ),
          ),
          (
            strings.communityGood,
            words(
              [
                details.item.category.name,
                if (details.area case final area?)
                  strings.communityIn(area.name)
                else
                  details.place(strings),
                details.terms(strings),
              ].join('\n'),
            ),
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.extraLarge),
            child: PageInset(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.smallMedium,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: AppTypography.title2
                          .withWeight(FontWeight.w700)
                          .style(scheme.onSurface),
                    ),
                  ),
                  child,
                ],
              ),
            ),
          ),
      ],
    );
  }
}
