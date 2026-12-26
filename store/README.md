# StrasseStore catalog

This directory contains the public StrasseStore index consumed by StrasseBrowser.

## Catalog format

The catalog is JSON with `schemaVersion: 1` and an `addons` array. Each approved entry contains:

- `id`: stable, lowercase module identifier.
- `name`, `version`, `description`, `author`: listing details.
- `platforms`: explicit supported platform identifiers: `android`, `ios`, and/or `windows`.
- `packages`: URLs keyed by platform. Only include a platform after a compatible package has been built and tested.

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
    "android": "https://example.org/example-android.zip",
    "ios": "https://example.org/example-ios.zip",
    "windows": "https://example.org/example-windows.zip"
  }
}
```

## Important

A shared listing does not make one binary compatible with every browser engine. Each platform package must use the Strasse extension adapter supported by that platform and be tested on its target engine. Do not list a platform unless a package exists and has passed review.

This repository currently starts with an empty catalog. Public entries need a maintainer review process, package integrity checks, permissions review, and signed release metadata before they should be treated as trusted.
