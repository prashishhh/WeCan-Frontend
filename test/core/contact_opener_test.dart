import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/links/contact_opener.dart';

void main() {
  test('hands a number and an address to the phone', () async {
    final opened = <Uri>[];
    final opener = UrlLauncherContactOpener(
      launch: (url) async {
        opened.add(url);
        return true;
      },
    );
    expect(await opener.call('1098'), isTrue);
    expect(await opener.write('help@we-can.test'), isTrue);
    expect(opened.map((url) => '$url'), [
      'tel:1098',
      'mailto:help@we-can.test',
    ]);
  });

  test('refuses anything that is not a number', () async {
    final opener = UrlLauncherContactOpener(
      launch: (_) => throw StateError('must not open'),
    );
    for (final number in ['', '1', '*#06#', '100;ext=1', '100 200']) {
      expect(await opener.call(number), isFalse, reason: number);
    }
  });

  test('a device without a phone app is reported', () async {
    final opener = UrlLauncherContactOpener(
      launch: (_) => throw PlatformException(code: 'none'),
    );
    expect(await opener.call('100'), isFalse);
  });
}
