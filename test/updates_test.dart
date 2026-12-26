import 'package:flutter_test/flutter_test.dart';
import 'package:strasse_browser/services/updates.dart';

void main() {
  group('StrasseUpdateService.compareVersions', () {
    test('compares numeric version components', () {
      expect(StrasseUpdateService.compareVersions('1.10.0', '1.9.9'), greaterThan(0));
      expect(StrasseUpdateService.compareVersions('2.0.0', '2.0.1'), lessThan(0));
    });

    test('treats a stable release as newer than its prerelease', () {
      expect(StrasseUpdateService.compareVersions('1.2.0', '1.2.0-beta.3'), greaterThan(0));
      expect(StrasseUpdateService.compareVersions('1.2.0-beta.3', '1.2.0'), lessThan(0));
    });

    test('compares numeric prerelease identifiers numerically', () {
      expect(
        StrasseUpdateService.compareVersions('1.2.0-beta.10', '1.2.0-beta.2'),
        greaterThan(0),
      );
    });

    test('uses the build number to distinguish CI builds', () {
      expect(StrasseUpdateService.compareVersions('1.2.0+8', '1.2.0+7'), greaterThan(0));
      expect(StrasseUpdateService.compareVersions('1.2.0+7', '1.2.0+7'), 0);
    });

    test('rejects malformed versions instead of guessing', () {
      expect(
        () => StrasseUpdateService.compareVersions('1.2', '1.2.0'),
        throwsFormatException,
      );
    });
  });
}
