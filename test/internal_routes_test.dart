import 'package:flutter_test/flutter_test.dart';
import 'package:strasse_browser/core/internal_routes.dart';
import 'package:strasse_browser/core/constants.dart';
import 'package:strasse_browser/core/utils.dart';

void main() {
  group('Strasse internal routes', () {
    test('recognizes all public internal pages', () {
      for (final page in [
        'newtab',
        'home',
        'settings',
        'update',
        'about',
        'addons',
        'addson',
        'account',
        'themes',
      ]) {
        expect(strasseInternalPage('strasse://$page'), page);
      }
    });

    test('retains the old home route as a legacy alias', () {
      expect(strasseInternalPage('pyramid://home'), 'home');
    });

    test('preserves strasse routes typed in the address bar', () {
      expect(
        resolveInput('strasse://settings', kSearchEngines.first),
        'strasse://settings',
      );
    });

    test('recognizes a route with a path and query', () {
      expect(
        strasseInternalPage('strasse://settings/privacy?source=menu'),
        'settings',
      );
    });

    test('does not classify ordinary web URLs as internal', () {
      expect(strasseInternalPage('https://example.com'), isNull);
      expect(isStrasseInternalUrl('http://strasse://settings'), isFalse);
      expect(isStrasseInternalUrl('about:blank'), isFalse);
    });

    test('builds canonical Strasse URLs', () {
      expect(strasseInternalUrl('settings'), 'strasse://settings');
      expect(strasseInternalUrl('addson'), 'strasse://addson');
      expect(
        () => strasseInternalUrl('unknown'),
        throwsArgumentError,
      );
    });

    test('resolves page titles', () {
      expect(strasseInternalTitle('strasse://update'), 'Mise à jour');
      expect(strasseInternalTitle('strasse://themes'), 'Thèmes');
      expect(strasseInternalTitle('https://example.com'), 'StrasseBrowser');
    });
  });
}
