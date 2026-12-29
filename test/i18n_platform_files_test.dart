import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saber/i18n/strings.g.dart';

void main() {
  group('Locales listed in platform files', () {
    test('ios/Runner/Info.plist', () async {
      var contents = await File('ios/Runner/Info.plist').readAsString();

      // trim to this section to make failed tests more readable
      final start = contents.indexOf('<key>CFBundleLocalizations</key>');
      contents = contents.substring(start, contents.indexOf('</array>', start));

      for (final locale in AppLocaleUtils.supportedLocales) {
        var localeCode = locale.toLanguageTag();
        localeCode =
            {
              'pt-BR': 'pt_BR',
              'zh-Hans-CN': 'zh_CN',
              'zh-Hant-TW': 'zh_TW',
            }[localeCode] ??
            localeCode;

        expect(contents, contains('<string>$localeCode</string>'));
      }
    });
  });
}
