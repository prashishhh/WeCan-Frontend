import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_pending.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/lists/list_filter.dart';

/// Everything that can be changed about a community. A tap on an answer
/// opens its own page.
class EditCommunityPage extends ConsumerWidget {
  const EditCommunityPage({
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
    final form = CommunityForm.of(details);
    final categories = ref
        .watch(listCategoriesProvider(ItemType.community))
        .value;
    final next = details.newCover;
    final photo = next != null && !next.isRefused
        ? next.links.large
        : details.item.cover?.large;
    void openCover() =>
        onOpen(CommunityPartDestination(communityId, CommunityPart.cover));
    return AskPage(
      title: strings.editCommunityTitle,
      isStep: true,
      onBack: onBack,
      children: [
        PageInset(
          child: Pressable(
            onTap: openCover,
            radius: AppRadius.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Cover(photo: photo),
                Container(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.minTapTarget,
                  ),
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    photo == null
                        ? strings.makeCommunityAddPhoto
                        : strings.makeCommunityChangePhoto,
                    style: AppTypography.callout
                        .withWeight(FontWeight.w600)
                        .style(Theme.of(context).colorScheme.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final answer in CommunityAnswer.values)
          _Row(
            label: _label(answer, strings),
            value: switch (answer) {
              CommunityAnswer.name => form.name,
              CommunityAnswer.about => form.description,
              CommunityAnswer.rules => form.rules,
              CommunityAnswer.kind =>
                categories
                        ?.where((one) => one.code == form.category)
                        .firstOrNull
                        ?.name ??
                    details.item.category.name,
              CommunityAnswer.place => _place(form, strings),
              CommunityAnswer.visibility => strings.makeCommunityVisibility(
                form.visibility.name,
              ),
              CommunityAnswer.joining => strings.makeCommunityJoining(
                form.joining.name,
              ),
            },
            waits: _waits(answer, details)
                ? answer.index <= CommunityAnswer.rules.index
                      ? strings.editCommunityWaits
                      : strings.editCommunityWaitsChoice
                : null,
            onTap: () =>
                onOpen(CommunityAnswerDestination(communityId, answer)),
          ),
      ],
    );
  }

  static String _label(CommunityAnswer answer, AppLocalizations strings) =>
      switch (answer) {
        CommunityAnswer.name => strings.editCommunityName,
        CommunityAnswer.about => strings.editCommunityAbout,
        CommunityAnswer.rules => strings.editCommunityRules,
        CommunityAnswer.kind => strings.editCommunityKind,
        CommunityAnswer.place => strings.editCommunityPlace,
        CommunityAnswer.visibility => strings.editCommunityVisibility,
        CommunityAnswer.joining => strings.editCommunityJoining,
      };

  static String _place(CommunityForm form, AppLocalizations strings) {
    final city = form.sentArea?.name;
    return switch (form.scope) {
      CommunityScope.local when city != null => strings.communityIn(city),
      CommunityScope.regional when city != null => strings.communityWhere(
        strings.communityWholeRegion,
        city,
      ),
      CommunityScope.global => strings.communityEverywhere,
      _ => strings.makeCommunityScope(form.scope.name),
    };
  }

  /// Whether the team still looks at a new [answer].
  static bool _waits(CommunityAnswer answer, CommunityDetails details) {
    final change = details.change;
    if (change == null) return false;
    return switch (answer) {
      CommunityAnswer.name => change.name != details.item.name,
      CommunityAnswer.about => change.description != details.description,
      CommunityAnswer.rules => change.rules != details.rules,
      CommunityAnswer.kind => change.category != details.item.category.code,
      CommunityAnswer.place =>
        change.scope != details.scope || change.area != details.area,
      CommunityAnswer.visibility => change.visibility != details.visibility,
      CommunityAnswer.joining => false,
    };
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.photo});

  final String? photo;

  static const _height = 132.0;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.card),
    child: SizedBox(
      height: _height,
      child: PhotoOr(
        source: photo,
        builder: (context, photo, onFailed) => photo == null
            ? ColoredBox(color: AppPanelColors.of(context).feature)
            : Photo(photo, onFailed: onFailed),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    required this.waits,
    required this.onTap,
  });

  final String label;
  final String value;

  /// Said while the team looks at it.
  final String? waits;
  final VoidCallback onTap;

  /// The whole text is on its own page.
  static const _mostLines = 4;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final waits = this.waits;
    return Pressable(
      onTap: onTap,
      child: PageInset(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.extraSmall / 2,
            children: [
              Text(
                label,
                style: AppTypography.subheadline.style(
                  AppPanelColors.of(context).secondary,
                ),
              ),
              Text(
                value,
                maxLines: _mostLines,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title3.style(scheme.onSurface),
              ),
              if (waits != null)
                Text(
                  waits,
                  style: AppTypography.subheadline.style(scheme.primary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
