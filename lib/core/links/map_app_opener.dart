import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Hands a place to the phone's own map app. The app itself shows no map
/// and never asks where the phone is.
abstract interface class MapAppOpener {
  /// Opens the map app at the place and reports whether it opened.
  Future<bool> open({
    required double latitude,
    required double longitude,
    required String name,
  });
}

final mapAppOpenerProvider = Provider<MapAppOpener>(
  (ref) => const UrlLauncherMapAppOpener(),
);

/// Uses the addresses that map apps answer to: Apple Maps on iPhone, and
/// whichever map app the person chose on Android. Everything else gets the
/// OpenStreetMap website.
final class UrlLauncherMapAppOpener implements MapAppOpener {
  const UrlLauncherMapAppOpener({this._launch = _defaultLaunch});

  final Future<bool> Function(Uri url) _launch;

  static Future<bool> _defaultLaunch(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  @override
  Future<bool> open({
    required double latitude,
    required double longitude,
    required String name,
  }) async {
    if (!latitude.isFinite || latitude.abs() > 90) return false;
    if (!longitude.isFinite || longitude.abs() > 180) return false;
    try {
      return await _launch(
        addressFor(
          kIsWeb ? null : defaultTargetPlatform,
          latitude: latitude,
          longitude: longitude,
          name: name,
        ),
      );
    } on Exception {
      // A phone without a map app is reported, never thrown.
      return false;
    }
  }

  /// The address for [platform], or for a browser when it is null.
  @visibleForTesting
  static Uri addressFor(
    TargetPlatform? platform, {
    required double latitude,
    required double longitude,
    required String name,
  }) {
    final point = '$latitude,$longitude';
    return switch (platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => Uri.https(
        'maps.apple.com',
        '/',
        {'daddr': point},
      ),
      // Android reads a name in brackets after the point. A bracket in the
      // name itself would end it early.
      TargetPlatform.android => Uri.parse(
        'geo:$point?q=$point'
        '(${Uri.encodeComponent(name.replaceAll(RegExp('[()]'), ' '))})',
      ),
      _ => Uri.https('www.openstreetmap.org', 'directions', {'to': point}),
    };
  }
}
