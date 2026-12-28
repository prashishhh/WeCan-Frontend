import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:we_can/core/config/app_config.dart';

/// Opens public web pages, such as legal documents, outside the app's own
/// screens.
abstract interface class ExternalLinkOpener {
  /// Opens [url] and reports whether it opened.
  ///
  /// Returns false, without opening anything, for an address that is not
  /// HTTPS or whose host is not on the allow-list.
  Future<bool> open(Uri url);

  /// Opens an address that WeCan's team checked before the backend sends
  /// it, such as the credit of a photo or the link of an online event.
  ///
  /// Its host cannot be known in advance, so any HTTPS address without
  /// credentials is allowed. Never pass an address that only a person
  /// typed, see decision 0006.
  Future<bool> openChecked(Uri url);
}

/// Where OpenStreetMap explains its licence. The page of a place links to
/// it, as the licence asks, see decision 0005.
final openStreetMapCopyright = Uri.https('www.openstreetmap.org', 'copyright');

/// Supplies the link opener, allowing only the hosts of configured pages and
/// OpenStreetMap's.
final externalLinkOpenerProvider = Provider<ExternalLinkOpener>((ref) {
  final config = ref.watch(appConfigProvider);
  return UrlLauncherLinkOpener(
    allowedHosts: {
      config.privacyPolicyUrl.host,
      config.termsOfServiceUrl.host,
      openStreetMapCopyright.host,
    },
  );
});

/// Opens pages in the platform's in-app browser sheet (Safari View
/// Controller on iOS, Custom Tabs on Android), which shares no cookies or
/// JavaScript bridge with the app.
final class UrlLauncherLinkOpener implements ExternalLinkOpener {
  UrlLauncherLinkOpener({
    required Set<String> allowedHosts,
    Future<bool> Function(Uri url, LaunchMode mode)? launch,
  }) : _allowedHosts = {for (final host in allowedHosts) host.toLowerCase()},
       _launch = launch ?? _defaultLaunch;

  final Set<String> _allowedHosts;
  final Future<bool> Function(Uri url, LaunchMode mode) _launch;

  static Future<bool> _defaultLaunch(Uri url, LaunchMode mode) =>
      launchUrl(url, mode: mode);

  /// Reports whether [url] may be opened: HTTPS, no credentials and an
  /// allowed host.
  bool allows(Uri url) =>
      _isSafe(url) && _allowedHosts.contains(url.host.toLowerCase());

  static bool _isSafe(Uri url) =>
      url.scheme == 'https' && url.userInfo.isEmpty && url.host.isNotEmpty;

  @override
  Future<bool> open(Uri url) async => allows(url) && await _show(url);

  @override
  Future<bool> openChecked(Uri url) async => _isSafe(url) && await _show(url);

  Future<bool> _show(Uri url) async {
    try {
      return await _launch(url, LaunchMode.inAppBrowserView);
    } on Exception {
      // A missing browser or a platform refusal is reported, never thrown.
      return false;
    }
  }
}
