import 'package:flutter_test/flutter_test.dart';

import '../lib/data/models.dart';

void main() {
  group('Safari desktop appearance preferences', () {
    test('defaults to classic Safari and separate tabs', () {
      const settings = BrowserSettings();

      expect(settings.b('safariLiquidGlass', false), isFalse);
      expect(settings.b('safariMacLiquidGlass', false), isFalse);
      expect(settings.str('safariMacTabLayout', 'separate'), 'separate');
      expect(settings.b('safariShowFavorites', true), isTrue);
      expect(settings.b('safariShowFrequentlyVisited', true), isTrue);
      expect(settings.b('safariShowPrivacyReport', true), isTrue);
    });

    test('persists desktop Liquid Glass independently from mobile Liquid Glass', () {
      final settings = const BrowserSettings()
          .with_('safariLiquidGlass', false)
          .with_('safariMacLiquidGlass', true)
          .with_('safariMacTabLayout', 'compact')
          .with_('safariShowFavorites', false)
          .with_('safariShowFrequentlyVisited', true)
          .with_('safariShowPrivacyReport', false);

      final restored = BrowserSettings.decode(settings.encode());

      expect(restored.b('safariLiquidGlass', false), isFalse);
      expect(restored.b('safariMacLiquidGlass', false), isTrue);
      expect(restored.str('safariMacTabLayout', 'separate'), 'compact');
      expect(restored.b('safariShowFavorites', true), isFalse);
      expect(restored.b('safariShowFrequentlyVisited', false), isTrue);
      expect(restored.b('safariShowPrivacyReport', true), isFalse);
    });

    test('changing iPhone Liquid Glass does not turn on macOS Liquid Glass', () {
      final settings = const BrowserSettings()
          .with_('safariLiquidGlass', true);
      final restored = BrowserSettings.decode(settings.encode());

      expect(restored.b('safariLiquidGlass', false), isTrue);
      expect(restored.b('safariMacLiquidGlass', false), isFalse);
      expect(restored.str('safariMacTabLayout', 'separate'), 'separate');
    });
  });
}
