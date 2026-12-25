import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';

/// Shows the consent line, with links to the Privacy Policy and the Terms
/// of Service. It is kept for the sign-up screen, where it will move once
/// that screen is built.
///
/// Links open in the platform's in-app browser sheet through
/// [ExternalLinkOpener], which only opens the configured HTTPS hosts.
class LegalNotice extends ConsumerStatefulWidget {
  const LegalNotice({super.key});

  @override
  ConsumerState<LegalNotice> createState() => _LegalNoticeState();
}

class _LegalNoticeState extends ConsumerState<LegalNotice> {
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => _open(ref.read(appConfigProvider).privacyPolicyUrl);
  late final _terms = TapGestureRecognizer()
    ..onTap = () => _open(ref.read(appConfigProvider).termsOfServiceUrl);

  /// Opens [url] and tells the person when it could not be opened.
  Future<void> _open(Uri url) async {
    final opened = await ref.read(externalLinkOpenerProvider).open(url);
    if (opened || !mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).linkOpenFailed)),
      );
  }

  @override
  void dispose() {
    _privacy.dispose();
    _terms.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final base = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final link = base?.copyWith(color: theme.colorScheme.onSurface);
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: '${strings.legalNoticeLead}\n'),
          TextSpan(
            text: strings.privacyPolicy,
            style: link,
            recognizer: _privacy,
            semanticsLabel: strings.privacyPolicy,
          ),
          TextSpan(text: ' ${strings.legalNoticeJoin} '),
          TextSpan(
            text: strings.termsOfService,
            style: link,
            recognizer: _terms,
            semanticsLabel: strings.termsOfService,
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
