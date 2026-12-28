import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/links/map_app_opener.dart';

void main() {
  Uri address(TargetPlatform? platform, {String name = 'City Park'}) =>
      UrlLauncherMapAppOpener.addressFor(
        platform,
        latitude: 27.6833,
        longitude: 84.4333,
        name: name,
      );

  test('uses the map app of each phone', () {
    expect(
      '${address(TargetPlatform.iOS)}',
      'https://maps.apple.com/?daddr=27.6833%2C84.4333',
    );
    expect(
      '${address(TargetPlatform.android)}',
      'geo:27.6833,84.4333?q=27.6833,84.4333(City%20Park)',
    );
    expect(address(null).host, 'www.openstreetmap.org');
  });

  test('a name cannot add anything to the address', () {
    final url = '${address(TargetPlatform.android, name: 'A)&q=1,1(B')}';
    expect(url, endsWith('(A%20%26q%3D1%2C1%20B)'));
  });

  test('refuses a point that is not on Earth', () async {
    final opened = <Uri>[];
    final opener = UrlLauncherMapAppOpener(
      launch: (url) async {
        opened.add(url);
        return true;
      },
    );
    for (final (latitude, longitude) in [
      (91.0, 0.0),
      (0.0, 181.0),
      (double.nan, 0.0),
    ]) {
      expect(
        await opener.open(latitude: latitude, longitude: longitude, name: ''),
        isFalse,
      );
    }
    expect(opened, isEmpty);
  });

  test('a phone without a map app is reported', () async {
    final opener = UrlLauncherMapAppOpener(
      launch: (_) => throw PlatformException(code: 'none'),
    );
    expect(
      await opener.open(latitude: 27, longitude: 84, name: 'City Park'),
      isFalse,
    );
  });
}
