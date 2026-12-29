import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/feedback/account_action.dart';
import 'package:we_can/design_system/widgets/layout/action_row.dart';
import 'package:we_can/design_system/widgets/layout/answer_row.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/load_page.dart';
import 'package:we_can/features/login/domain/device_session.dart';
import 'package:we_can/features/login/domain/sign_in_methods.dart';
import 'package:we_can/features/login/presentation/devices/device_text.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';

/// The ways into the account, and where it is signed in.
class SignInMethodsPage extends ConsumerStatefulWidget {
  const SignInMethodsPage({
    required this.onAddPassword,
    required this.onChangePassword,
    required this.onDevices,
    required this.onConfirmIdentity,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final VoidCallback onAddPassword;

  /// Opens the reset by code, which also changes a known password.
  final VoidCallback onChangePassword;
  final VoidCallback onDevices;
  final Future<bool> Function() onConfirmIdentity;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<SignInMethodsPage> createState() => _SignInMethodsPageState();
}

class _SignInMethodsPageState extends ConsumerState<SignInMethodsPage>
    with AccountAction {
  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<bool> confirmIdentity() => widget.onConfirmIdentity();

  Future<void> _changePassword() async {
    final sure = await showConfirmSheet(
      context,
      title: _strings.wayChangeTitle,
      message: _strings.wayChangeBody,
      confirmLabel: _strings.waySendCode,
      cancelLabel: _strings.cancel,
    );
    if (sure && mounted) widget.onChangePassword();
  }

  Future<void> _remove(SignInMethods methods, IdentityProvider provider) async {
    if (!methods.canRemove(provider)) return _offerPassword(provider);
    final strings = _strings;
    final name = strings.wayProvider(provider.name);
    final sure = await showConfirmSheet(
      context,
      title: strings.wayRemoveTitle(name),
      message: methods.hasPassword
          ? strings.wayRemovePassword
          : strings.wayRemoveOther(
              strings.wayProvider(
                methods.providers.firstWhere((other) => other != provider).name,
              ),
            ),
      confirmLabel: strings.wayRemoveAction(name),
      cancelLabel: strings.wayKeep,
    );
    if (!sure || !mounted) return;
    var isOnlyWay = false;
    final worked = await run(() async {
      try {
        await ref.read(signInMethodsRepositoryProvider).remove(provider);
      } on AppException catch (error) {
        // Another device removed the other ways meanwhile.
        if (error.code != 'last_sign_in_method') rethrow;
        isOnlyWay = true;
      }
    });
    if (!worked) return;
    ref.invalidate(signInMethodsProvider);
    if (isOnlyWay) return _offerPassword(provider);
    say(strings.wayRemoved(name));
  }

  Future<void> _offerPassword(IdentityProvider provider) async {
    final strings = _strings;
    final sure = await showConfirmSheet(
      context,
      title: strings.wayOnlyTitle,
      message: strings.wayOnlyBody(strings.wayProvider(provider.name)),
      confirmLabel: strings.wayAddPassword,
      cancelLabel: strings.cancel,
    );
    if (sure && mounted) widget.onAddPassword();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(signInMethodsProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    return LoadPage(
      title: _strings.settingsSignIn,
      value: ref.watch(signInMethodsProvider),
      onRetry: () => ref.invalidate(signInMethodsProvider),
      onBack: widget.onBack,
      builder: _page,
    );
  }

  Widget _page(SignInMethods methods) {
    final strings = _strings;
    return AskPage(
      title: strings.settingsSignIn,
      isStep: true,
      onBack: widget.onBack,
      children: [
        ActionRow(
          title: strings.wayPassword,
          line: methods.hasPassword ? null : strings.wayNotSet,
          trailing: PillButton(
            label: methods.hasPassword ? strings.wayChange : strings.wayAdd,
            semanticLabel: methods.hasPassword
                ? strings.changePassword
                : strings.wayAddPassword,
            kind: methods.hasPassword ? PillKind.quiet : PillKind.primary,
            onTap: isBusy
                ? null
                : methods.hasPassword
                ? _changePassword
                : widget.onAddPassword,
          ),
        ),
        for (final provider in methods.providers) ...[
          const SizedBox(height: AppSpacing.large),
          ActionRow(
            title: strings.wayProvider(provider.name),
            trailing: PillButton(
              label: strings.wayRemove,
              semanticLabel: strings.wayRemoveAction(
                strings.wayProvider(provider.name),
              ),
              kind: PillKind.quiet,
              onTap: isBusy ? null : () => _remove(methods, provider),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.large),
        AnswerRow(
          label: strings.devicesTitle,
          value: _devices(ref.watch(deviceSessionsProvider).value),
          onTap: widget.onDevices,
        ),
      ],
    );
  }

  String _devices(List<DeviceSession>? devices) {
    final here = devices?.where((device) => device.isCurrent).firstOrNull;
    if (devices == null || here == null) return _strings.blockedShow;
    final name = thisDeviceText(here, _strings);
    return devices.length == 1
        ? name
        : _strings.devicesMore(name, devices.length - 1);
  }
}
