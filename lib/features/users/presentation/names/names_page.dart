import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/buttons/round_icon_button.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/feature_words.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/sheet_page.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/users/domain/account_names.dart';
import 'package:we_can/features/users/presentation/names/name_kind.dart';
import 'package:we_can/features/users/presentation/names/names_text.dart';
import 'package:we_can/features/users/presentation/users_providers.dart';

/// The person's two public names, and when each may change again.
class NamesPage extends ConsumerWidget {
  const NamesPage({
    required this.onChange,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final void Function(NameKind kind, AccountNames names) onChange;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(accountNamesProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        onSessionEnded();
      }
    });
    final state = ref.watch(accountNamesProvider);
    final names = state.value;
    if (names != null) {
      return names.needsNew
          ? _TakenAway(names: names, onChange: onChange, onClose: onBack)
          : _names(context, names, now: ref.watch(clockProvider)());
    }
    final strings = AppLocalizations.of(context);
    final error = state.error;
    final isOffline =
        error is AppException &&
        (error.failure == AppFailure.networkUnavailable ||
            error.failure == AppFailure.timeout);
    return AskPage(
      title: strings.namesTitle,
      isStep: true,
      onBack: onBack,
      children: [
        if (error == null || state.isLoading)
          const _Loading()
        else
          PageInset(
            child: PageMessage(
              title: isOffline ? strings.offlineTitle : strings.homeFailedTitle,
              message: isOffline ? strings.offlineBody : strings.homeFailedBody,
              actionLabel: strings.tryAgain,
              onAction: () => ref.invalidate(accountNamesProvider),
            ),
          ),
      ],
    );
  }

  Widget _names(
    BuildContext context,
    AccountNames names, {
    required DateTime now,
  }) {
    final strings = AppLocalizations.of(context);
    return AskPage(
      title: strings.namesTitle,
      isStep: true,
      onBack: onBack,
      children: [
        _Name(
          label: strings.namesName,
          name: names.displayName,
          hint: strings.namesNameHint,
          changesFrom: names.canChangeDisplayName(now)
              ? null
              : names.displayNameFrom,
          onChange: () => onChange(NameKind.displayName, names),
        ),
        const SizedBox(height: AppSpacing.large),
        _Name(
          label: strings.usernameLabel,
          name: strings.profileAt(names.username),
          hint: strings.namesUsernameHint,
          changesFrom: names.canChangeUsername(now) ? null : names.usernameFrom,
          onChange: () => onChange(NameKind.username, names),
        ),
      ],
    );
  }
}

class _Name extends StatelessWidget {
  const _Name({
    required this.label,
    required this.name,
    required this.hint,
    required this.changesFrom,
    required this.onChange,
  });

  final String label;
  final String name;
  final String hint;

  /// Null when it can change now.
  final DateTime? changesFrom;
  final VoidCallback onChange;

  static const _maxScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final changesFrom = this.changesFrom;
    final small = AppTypography.subheadline.style(
      AppPanelColors.of(context).secondary,
    );
    return PageInset(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxScale,
        child: Row(
          spacing: AppSpacing.medium,
          children: [
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: small),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name,
                        style: AppTypography.poster.style(
                          Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    Text(
                      changesFrom == null
                          ? hint
                          : strings.namesAgain(namesDate(changesFrom, strings)),
                      style: small,
                    ),
                  ],
                ),
              ),
            ),
            if (changesFrom == null)
              Semantics(
                label: label,
                child: PillButton(
                  label: strings.namesChange,
                  kind: PillKind.quiet,
                  onTap: onChange,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shown after the team removed a name: what others see now, and the way
/// to a new one.
class _TakenAway extends StatelessWidget {
  const _TakenAway({
    required this.names,
    required this.onChange,
    required this.onClose,
  });

  final AccountNames names;
  final void Function(NameKind kind, AccountNames names) onChange;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    // One after the other when both are gone.
    final kind = names.needsDisplayName
        ? NameKind.displayName
        : NameKind.username;
    return SheetPage(
      toolbar: Align(
        alignment: AlignmentDirectional.topStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.extraSmall,
          ),
          child: RoundIconButton(
            icon: AppIcons.close,
            label: strings.close,
            onPhoto: true,
            onTap: onClose,
          ),
        ),
      ),
      toolbarHeight: AppSpacing.minTapTarget + AppSpacing.extraSmall * 2,
      top: FeatureWords(
        first: strings.namesChooseA,
        second: strings.namesNewName,
        message: strings.namesTakenAway,
      ),
      buttons: [
        WeCanButton(
          label: kind == NameKind.displayName
              ? strings.namesChoose
              : strings.namesChooseUsername,
          onPressed: () => onChange(kind, names),
        ),
      ],
      child: PageInset(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.small,
          children: [
            Text(
              kind == NameKind.displayName
                  ? strings.namesOthersSee
                  : strings.namesOthersSeeUsername,
              style: AppTypography.title3.style(
                Theme.of(context).colorScheme.onSurface,
              ),
            ),
            Text(
              strings.namesPickNow,
              style: AppTypography.body.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  static const _height = 72.0;

  @override
  Widget build(BuildContext context) => Skeleton(
    label: AppLocalizations.of(context).homeLoading,
    child: const PageInset(
      child: Column(
        spacing: AppSpacing.large,
        children: [
          SkeletonBox(height: _height, radius: AppRadius.large),
          SkeletonBox(height: _height, radius: AppRadius.large),
        ],
      ),
    ),
  );
}
