import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Hands a phone number or an address to the phone's own apps. The person
/// still presses "Call" or "Send" there; WeCan does neither by itself and
/// does not learn whether they did.
///
/// Pass only numbers and addresses that belong to the app, never one that a
/// person wrote.
abstract interface class ContactOpener {
  /// Opens the phone app at [number] and reports whether it opened.
  Future<bool> call(String number);

  /// Opens a new mail to [address] and reports whether it opened.
  Future<bool> write(String address);
}

final contactOpenerProvider = Provider<ContactOpener>(
  (ref) => const UrlLauncherContactOpener(),
);

final class UrlLauncherContactOpener implements ContactOpener {
  const UrlLauncherContactOpener({this._launch = _defaultLaunch});

  final Future<bool> Function(Uri url) _launch;

  static Future<bool> _defaultLaunch(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  static final _number = RegExp(r'^\+?[0-9]{3,15}$');

  @override
  Future<bool> call(String number) async =>
      _number.hasMatch(number) && await _open(Uri(scheme: 'tel', path: number));

  @override
  Future<bool> write(String address) =>
      _open(Uri(scheme: 'mailto', path: address));

  Future<bool> _open(Uri url) async {
    try {
      return await _launch(url);
    } on Exception {
      // A tablet without a phone app is reported, never thrown.
      return false;
    }
  }
}
