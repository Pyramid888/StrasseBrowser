# StrasseStore catalog

This directory contains the public StrasseStore index consumed by StrasseBrowser.

## Submit a module

Use the GitHub issue template **StrasseStore submission** to propose a module. A maintainer must review the source, permissions, platform adapters, package hashes and test evidence before adding it to the public catalog.

The initial catalog is intentionally empty. Do not publish a module unless its package exists and has passed platform-specific tests.

## Catalog format

The catalog is JSON with `schemaVersion: 1` and an `addons` array. Every approved entry contains:

- `id`: stable identifier matching `^[a-z0-9][a-z0-9._-]{0,80}$`.
- `name`, `version`, `description`, `author`: listing details.
- `platforms`: explicit supported identifiers: `android`, `ios`, and/or `windows`.
- `packages`: one object for each supported platform, containing an HTTPS `url` and its lowercase SHA-256 hex digest.

Example entry:

```json
{
  "id": "example-addon",
  "name": "Example add-on",
  "version": "1.0.0",
  "description": "A concise description.",
  "author": "Publisher",
  "platforms": ["android", "ios", "windows"],
  "packages": {
    "android": {
      "url": "https://example.org/example-android.zip",
      "sha256": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    },
    "ios": {
      "url": "https://example.org/example-ios.zip",
      "sha256": "1123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    },
    "windows": {
      "url": "https://example.org/example-windows.zip",
      "sha256": "2123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    }
  }
}
```

The client downloads the package, checks that the file is within the configured size limit, verifies SHA-256, and only then passes it to the current platform's extension adapter. A package that fails the check is not installed.

## Platform compatibility

A shared listing does not make one binary compatible with every browser engine. Each platform package must use the Strasse extension adapter supported by that platform and be tested on its target engine. Do not list a platform unless a package exists and has passed review.

The Store selection is linked to the signed-in Strasse account. Package installation remains a device-local action: when an add-on is selected on another device, StrasseStore offers the package built for that device rather than trying to copy an incompatible binary.

## Trust and review

The SHA-256 value detects a package that differs from the catalog entry; it does not prove that the publisher or the catalog itself is trustworthy. Maintainers must still review source code, permissions, origin access, license, privacy behavior, platform support, and release provenance before merging a listing. Signed package manifests and a dedicated publishing backend are not part of this initial catalog.
