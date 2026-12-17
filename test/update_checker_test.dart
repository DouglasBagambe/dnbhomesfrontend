import 'package:flutter_test/flutter_test.dart';
import 'package:homes/core/update/update_checker.dart';

void main() {
  test('parses a valid release feed', () {
    final r = AppRelease.tryParse({
      'versionCode': 5,
      'versionName': '1.2.0',
      'url': 'https://example.com/homes.apk',
      'notes': 'Faster maps',
      'minVersionCode': 3,
    })!;
    expect(r.versionCode, 5);
    expect(r.minVersionCode, 3);
    expect(r.url.host, 'example.com');
  });
  test('rejects non-https or malformed feeds', () {
    expect(AppRelease.tryParse({'versionCode': 5, 'url': 'http://x/a.apk'}),
        isNull);
    expect(AppRelease.tryParse({'versionCode': '5', 'url': 'https://x/a'}),
        isNull);
    expect(AppRelease.tryParse(null), isNull);
  });
  test('the check is off outside release Android builds', () {
    expect(UpdateChecker.enabled, isFalse);
  });
}
