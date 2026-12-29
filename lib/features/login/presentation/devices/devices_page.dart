import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/feedback/account_action.dart';
import 'package:we_can/design_system/widgets/layout/action_row.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/load_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/login/domain/device_session.dart';
import 'package:we_can/features/login/presentation/devices/device_text.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';

/// Every device signed in to the account, with the way to sign it out.
class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({
    required this.onConfirmIdentity,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final Future<bool> Function() onConfirmIdentity;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends ConsumerState<DevicesPage> with AccountAction {
  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<bool> confirmIdentity() => widget.onConfirmIdentity();

  Future<void> _signOut(DeviceSession device) async {
    final name = deviceInSentence(device);
    final sure = await showConfirmSheet(
      context,
      title: _strings.deviceSignOutTitle(name),
      message: _strings.deviceSignOutBody,
      confirmLabel: _strings.signOut,
      cancelLabel: _strings.cancel,
    );
    if (!sure || !mounted) return;
    final worked = await run(() async {
      try {
        await ref.read(sessionRepositoryProvider).signOutDevice(device.id);
      } on AppException catch (error) {
        // Signed out already, which is what the person wants.
        if (error.failure != AppFailure.notFound) rethrow;
      }
    });
    if (!worked) return;
    ref.invalidate(deviceSessionsProvider);
    say(_strings.deviceSignedOut(name));
  }

  Future<void> _signOutOthers() async {
    final sure = await showConfirmSheet(
      context,
      title: _strings.devicesSignOutOthersTitle,
      message: _strings.devicesSignOutOthersBody,
      confirmLabel: _strings.signOut,
      cancelLabel: _strings.cancel,
    );
    if (!sure || !mounted) return;
    if (!await run(() => ref.read(sessionRepositoryProvider).signOutOthers())) {
      return;
    }
    ref.invalidate(deviceSessionsProvider);
    say(_strings.devicesSignedOut);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(deviceSessionsProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    return LoadPage(
      title: _strings.devicesTitle,
      value: ref.watch(deviceSessionsProvider),
      onRetry: () => ref.invalidate(deviceSessionsProvider),
      onBack: widget.onBack,
      builder: _page,
    );
  }

  Widget _page(List<DeviceSession> devices) {
    final strings = _strings;
    final now = ref.watch(clockProvider)();
    final others = [
      for (final device in devices)
        if (!device.isCurrent) device,
    ];
    return AskPage(
      title: strings.devicesTitle,
      isStep: true,
      onBack: widget.onBack,
      second: others.isEmpty
          ? null
          : (label: strings.devicesSignOutOthers, onTap: _signOutOthers),
      children: [
        for (final device in devices)
          if (device.isCurrent)
            ActionRow(
              title: thisDeviceText(device, strings),
              line: deviceSignedInText(device, strings),
            ),
        for (final device in others) ...[
          const SizedBox(height: AppSpacing.large),
          ActionRow(
            title: device.device,
            line: deviceUsedText(device, strings, now: now),
            trailing: PillButton(
              label: strings.signOut,
              semanticLabel: strings.deviceSignOutTitle(
                deviceInSentence(device),
              ),
              kind: PillKind.quiet,
              onTap: isBusy ? null : () => _signOut(device),
            ),
          ),
        ],
        if (others.isEmpty) ...[
          const SizedBox(height: AppSpacing.large),
          PageInset(
            child: Text(
              strings.devicesAlone,
              style: AppTypography.callout.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
