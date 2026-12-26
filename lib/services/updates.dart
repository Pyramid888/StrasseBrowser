import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class StrasseUpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final bool updateAvailable;
  final String releasePage;
  final String? windowsInstallerUrl;
  final String? releaseNotes;

  const StrasseUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.updateAvailable,
    required this.releasePage,
    this.windowsInstallerUrl,
    this.releaseNotes,
  });
}

class StrasseUpdateService {
  static const repository = 'Pyramid888/StrasseBrowser';
  static const _pubspecUrl =
      'https://raw.githubusercontent.com/Pyramid888/StrasseBrowser/main/pubspec.yaml';
  static const _latestReleaseUrl =
      'https://api.github.com/repos/Pyramid888/StrasseBrowser/releases/latest';
  static const _releasesPage =
      'https://github.com/Pyramid888/StrasseBrowser/releases';

  static Future<StrasseUpdateInfo> check() async {
    final package = await PackageInfo.fromPlatform();
    final current = _fullVersion(package);
    final client = http.Client();

    try {
      final pubspec = await client
          .get(
            Uri.parse(_pubspecUrl),
            headers: const {'Accept': 'text/plain'},
          )
          .timeout(const Duration(seconds: 12));
      if (pubspec.statusCode != HttpStatus.ok) {
        throw HttpException(
          'GitHub a répondu HTTP ${pubspec.statusCode} pour pubspec.yaml.',
        );
      }

      final match = RegExp(
        r'^version:\s*([^\s#]+)',
        multiLine: true,
      ).firstMatch(pubspec.body);
      if (match == null) {
        throw const FormatException(
          'La version GitHub est absente de pubspec.yaml.',
        );
      }

      final latest = match.group(1)!.trim();
      final newer = compareVersions(latest, current) > 0;
      var releasePage = _releasesPage;
      String? installerUrl;
      String? notes;

      try {
        final response = await client
            .get(
              Uri.parse(_latestReleaseUrl),
              headers: const {'Accept': 'application/vnd.github+json'},
            )
            .timeout(const Duration(seconds: 8));

        if (response.statusCode == HttpStatus.ok) {
          final release = jsonDecode(response.body) as Map<String, dynamic>;
          final releaseTag = release['tag_name'] as String? ?? '';
          final tagVersion = RegExp(
            r'(\\d+\\.\\d+\\.\\d+(?:-[0-9A-Za-z.-]+)?)(?:\\+\\d+)?
            releasePage = release['html_url'] as String? ?? _releasesPage;
            notes = release['body'] as String?;
            final assets = release['assets'] as List? ?? const [];
            for (final item in assets) {
              if (item is Map<String, dynamic> &&
                  item['name'] == 'StrasseBrowser-Windows-Setup.exe') {
                installerUrl = item['browser_download_url'] as String?;
                break;
              }
            }
          }
        }
      } catch (_) {
        // Keep the source version comparison even when release metadata is unavailable.
      }

      return StrasseUpdateInfo(
        currentVersion: current,
        latestVersion: latest,
        updateAvailable: newer,
        releasePage: releasePage,
        windowsInstallerUrl: installerUrl,
        releaseNotes: notes,
      );
    } finally {
      client.close();
    }
  }

  static String _fullVersion(PackageInfo package) {
    final version = package.version.trim();
    final build = package.buildNumber.trim();
    if (build.isEmpty || build == '0') return version;
    return '$version+$build';
  }

  static int compareVersions(String first, String second) {
    final a = _parse(first);
    final b = _parse(second);

    for (var index = 0; index < 3; index++) {
      final comparison = a.parts[index].compareTo(b.parts[index]);
      if (comparison != 0) return comparison;
    }

    if (a.preRelease.isEmpty != b.preRelease.isEmpty) {
      return a.preRelease.isEmpty ? 1 : -1;
    }

    if (a.preRelease.isNotEmpty && b.preRelease.isNotEmpty) {
      final sharedLength = a.preRelease.length < b.preRelease.length
          ? a.preRelease.length
          : b.preRelease.length;

      for (var index = 0; index < sharedLength; index++) {
        final left = a.preRelease[index];
        final right = b.preRelease[index];
        final leftNumber = int.tryParse(left);
        final rightNumber = int.tryParse(right);

        final comparison = leftNumber != null && rightNumber != null
            ? leftNumber.compareTo(rightNumber)
            : leftNumber != null
                ? -1
                : rightNumber != null
                    ? 1
                    : left.compareTo(right);

        if (comparison != 0) return comparison;
      }

      if (a.preRelease.length != b.preRelease.length) {
        return a.preRelease.length.compareTo(b.preRelease.length);
      }
    }

    // Strasse also compares its CI build number so a newer +build can be
    // offered even when the public semantic version has not changed.
    return a.build.compareTo(b.build);
  }

  static _ParsedVersion _parse(String value) {
    final match = RegExp(
      r'^v?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+(\d+))?$',
    ).firstMatch(value.trim());

    if (match == null) {
      throw FormatException('Format de version non pris en charge : $value');
    }

    return _ParsedVersion(
      [
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      ],
      match.group(4)?.split('.') ?? const <String>[],
      int.tryParse(match.group(5) ?? '0') ?? 0,
    );
  }
}

class _ParsedVersion {
  final List<int> parts;
  final List<String> preRelease;
  final int build;

  const _ParsedVersion(this.parts, this.preRelease, this.build);
}
,
          ).firstMatch(releaseTag);
          final publishedReleaseVersion = tagVersion?.group(1);

          // Never install an asset belonging to a release older than the
          // source version currently published on the main branch.
          final sourceReleaseVersion = latest.split('+').first;
          if (publishedReleaseVersion == sourceReleaseVersion) {
            releasePage = release['html_url'] as String? ?? _releasesPage;
            notes = release['body'] as String?;
            final assets = release['assets'] as List? ?? const [];
            for (final item in assets) {
              if (item is Map<String, dynamic> &&
                  item['name'] == 'StrasseBrowser-Windows-Setup.exe') {
                installerUrl = item['browser_download_url'] as String?;
                break;
              }
            }
          }
        }
      } catch (_) {
        // Keep the source version comparison even when release metadata is unavailable.
      }

      return StrasseUpdateInfo(
        currentVersion: current,
        latestVersion: latest,
        updateAvailable: newer,
        releasePage: releasePage,
        windowsInstallerUrl: installerUrl,
        releaseNotes: notes,
      );
    } finally {
      client.close();
    }
  }

  static String _fullVersion(PackageInfo package) {
    final version = package.version.trim();
    final build = package.buildNumber.trim();
    if (build.isEmpty || build == '0') return version;
    return '$version+$build';
  }

  static int compareVersions(String first, String second) {
    final a = _parse(first);
    final b = _parse(second);

    for (var index = 0; index < 3; index++) {
      final comparison = a.parts[index].compareTo(b.parts[index]);
      if (comparison != 0) return comparison;
    }

    if (a.preRelease.isEmpty != b.preRelease.isEmpty) {
      return a.preRelease.isEmpty ? 1 : -1;
    }

    if (a.preRelease.isNotEmpty && b.preRelease.isNotEmpty) {
      final sharedLength = a.preRelease.length < b.preRelease.length
          ? a.preRelease.length
          : b.preRelease.length;

      for (var index = 0; index < sharedLength; index++) {
        final left = a.preRelease[index];
        final right = b.preRelease[index];
        final leftNumber = int.tryParse(left);
        final rightNumber = int.tryParse(right);

        final comparison = leftNumber != null && rightNumber != null
            ? leftNumber.compareTo(rightNumber)
            : leftNumber != null
                ? -1
                : rightNumber != null
                    ? 1
                    : left.compareTo(right);

        if (comparison != 0) return comparison;
      }

      if (a.preRelease.length != b.preRelease.length) {
        return a.preRelease.length.compareTo(b.preRelease.length);
      }
    }

    // Strasse also compares its CI build number so a newer +build can be
    // offered even when the public semantic version has not changed.
    return a.build.compareTo(b.build);
  }

  static _ParsedVersion _parse(String value) {
    final match = RegExp(
      r'^v?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+(\d+))?$',
    ).firstMatch(value.trim());

    if (match == null) {
      throw FormatException('Format de version non pris en charge : $value');
    }

    return _ParsedVersion(
      [
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      ],
      match.group(4)?.split('.') ?? const <String>[],
      int.tryParse(match.group(5) ?? '0') ?? 0,
    );
  }
}

class _ParsedVersion {
  final List<int> parts;
  final List<String> preRelease;
  final int build;

  const _ParsedVersion(this.parts, this.preRelease, this.build);
}
