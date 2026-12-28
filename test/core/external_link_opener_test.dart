import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:we_can/core/links/external_link_opener.dart';

void main() {
  late List<(Uri, LaunchMode)> launched;
  late UrlLauncherLinkOpener opener;

  setUp(() {
    launched = [];
    opener = UrlLauncherLinkOpener(
      allowedHosts: {'We-Can.test'},
      launch: (url, mode) async {
        launched.add((url, mode));
        return true;
      },
    );
  });

  test('opens allowed HTTPS pages in the in-app browser sheet', () async {
    final url = Uri.parse('https://we-can.test/privacy');
    expect(await opener.open(url), isTrue);
    expect(launched, [(url, LaunchMode.inAppBrowserView)]);
  });

  test(
    'refuses other schemes, hosts and credentials without launching',
    () async {
      for (final url in [
        'http://we-can.test/privacy',
        'https://evil.test/privacy',
        'https://we-can.test.evil.test/privacy',
        'https://user:pass@we-can.test/privacy',
        'javascript:alert(1)',
        'file:///etc/passwd',
        'intent://we-can.test#Intent;end',
      ]) {
        expect(await opener.open(Uri.parse(url)), isFalse, reason: url);
      }
      expect(launched, isEmpty);
    },
  );

  test('reports a platform failure instead of throwing', () async {
    final failing = UrlLauncherLinkOpener(
      allowedHosts: {'we-can.test'},
      launch: (url, mode) async => throw Exception('no browser'),
    );
    expect(await failing.open(Uri.parse('https://we-can.test/terms')), isFalse);
  });

  test('opens a checked address on any host, but only over HTTPS', () async {
    final credit = Uri.parse('https://photos.test/42');
    expect(await opener.openChecked(credit), isTrue);
    for (final url in [
      'http://photos.test/42',
      'https://user:pass@photos.test/42',
      'javascript:alert(1)',
      'tel:100',
      'https:',
    ]) {
      expect(await opener.openChecked(Uri.parse(url)), isFalse, reason: url);
    }
    expect(launched, [(credit, LaunchMode.inAppBrowserView)]);
  });
}
