import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';

/// The line above Create account saying that creating the account accepts
/// the Terms of Service and acknowledges the Privacy Policy, with a link to
/// each.
///
/// The links open the exact versions being agreed to, in the platform's
/// in-app browser sheet through [ExternalLinkOpener].
class AccountTerms extends ConsumerStatefulWidget {
  const AccountTerms({
    required this.termsUrl,
    required this.privacyUrl,
    super.key,
  });

  final Uri termsUrl;
  final Uri privacyUrl;

  @override
  ConsumerState<AccountTerms> createState() => _AccountTermsState();
}

class _AccountTermsState extends ConsumerState<AccountTerms> {
  late final _terms = TapGestureRecognizer()
    ..onTap = () => _open(widget.termsUrl);
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => _open(widget.privacyUrl);

  /// Opens [url] and tells the person when it could not be opened.
  Future<void> _open(Uri url) async {
    final opened = await ref.read(externalLinkOpenerProvider).open(url);
    if (opened || !mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).linkOpenFailed)),
      );
  }

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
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
          TextSpan(text: '${strings.accountTermsLead} '),
          TextSpan(
            text: strings.termsOfService,
            style: link,
            recognizer: _terms,
            semanticsLabel: strings.termsOfService,
          ),
          TextSpan(text: ' ${strings.accountTermsJoin} '),
          TextSpan(
            text: strings.privacyPolicy,
            style: link,
            recognizer: _privacy,
            semanticsLabel: strings.privacyPolicy,
          ),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
