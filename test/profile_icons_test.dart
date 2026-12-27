import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:strasse_browser/ui/shared/profile_icons.dart';

void main() {
  test('browser profiles use different icon vocabularies', () {
    expect(BrowserProfileIcons.action('strasse', 'tabs'), isNot(BrowserProfileIcons.action('material', 'tabs')));
    expect(BrowserProfileIcons.action('ios', 'settings'), isNot(BrowserProfileIcons.action('fluent', 'settings')));
    expect(BrowserProfileIcons.action('retro', 'tabs'), isNot(BrowserProfileIcons.action('oneui', 'tabs')));
    expect(BrowserProfileIcons.category('strasse', 'privacy'), isNot(BrowserProfileIcons.category('material', 'privacy')));
  });

  test('unknown actions preserve their supplied fallback', () {
    expect(BrowserProfileIcons.action('strasse', 'unknown', fallback: Icons.star), Icons.star);
  });
}
