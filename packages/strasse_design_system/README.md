# Strasse Design System

A Flutter design system shared by Strasse and Pyramid applications. It is intentionally **application-agnostic**: it does not know about browser tabs, address bars, mail folders, maps, messages, or any product-specific feature.

The package works like a small CSS design-token layer:

1. **Global tokens** define raw design values: palette, type scale, spacing, geometry, elevation and motion.
2. **Semantic tokens** give those values stable roles: canvas, surface, raised surface, text, accent, focus, selection and divider.
3. **Viewport profiles** adapt the same design identity to mobile, tablet and desktop ergonomics.
4. **Generic primitives** consume tokens for surfaces, controls, search fields and section headings.
5. **Application adapters** compose those primitives into the app's own controls. An app does not fork or rewrite the theme.

## Install from a sibling app

For an app in the same workspace:

```yaml
dependencies:
  strasse_design_system:
    path: ../StrasseBrowser/packages/strasse_design_system
```

For another app that consumes this source from GitHub:

```yaml
dependencies:
  strasse_design_system:
    git:
      url: https://github.com/Pyramid888/StrasseBrowser.git
      ref: main
      path: packages/strasse_design_system
```

Pin a commit or release tag when an app needs a reproducible design-system version.

## Use

```dart
import 'package:strasse_design_system/strasse_design_system.dart';

final theme = StrasseDesignSystem.themeData(
  profileId: 'oneui',
  brightness: Brightness.light,
  target: DesignTarget.mobile,
);

MaterialApp(
  theme: theme,
  home: const MyAppHome(),
);
```

Read semantic tokens from any descendant:

```dart
final tokens = Theme.of(context).extension<StrasseDesignTheme>()!;
final spacing = tokens.profile.spacing;
final palette = tokens.palette;
final viewport = tokens.viewport;
```

Use the shared primitives in any app:

```dart
StrasseSurface(
  level: StrasseSurfaceLevel.raised,
  padding: EdgeInsets.all(spacing.lg),
  child: const MyFeatureCard(),
);

StrasseSearchField(
  hintText: 'Search',
  onSubmitted: handleSearch,
);
```

## CSS token bridge

The package includes `assets/strasse-design-tokens.css`. Web-based apps can apply the same semantic roles by setting `data-strasse-profile` to `strasse`, `oneui`, `ios`/`safari`, `material`/`chrome`, `fluent`/`edge`, or `retro`, and `data-strasse-target` to `mobile`, `tablet`, or `desktop` on the application root. The CSS file includes light/dark variables, responsive geometry and motion tokens. It is an interop surface; the Flutter profiles remain the runtime source used by Flutter apps.

## Profiles

| ID | Visual reference | Mobile adaptation | Desktop adaptation |
|---|---|---|---|
| `strasse` | Original Strasse identity | Comfortable, clear surfaces | Structured, compact workspace |
| `oneui` | Samsung One UI / Samsung Internet | Large hierarchy, reachable controls, sheet menus | Compact Chromium-like chrome, generous surfaces |
| `ios` | Safari / Apple platforms | Bottom controls and translucent functional layer | Integrated toolbar and compact tab chrome |
| `material` | Chrome / Material 3 | Tonal surfaces and expressive rounded controls | Dense tab strip and pill-like search field |
| `fluent` | Edge / Fluent 2 | Bottom navigation and lightweight acrylic panels | Side navigation, compact controls and command surfaces |
| `retro` | Safari iOS 6 / Internet Explorer 8 Aero | Skeuomorphic mobile controls | Classic compact chrome and beveled surfaces |

The profile ID is deliberately generic. An app can reuse any profile without inheriting browser-specific behavior. Component-level tokens include the omnibox/search field, toolbar icon size and gaps, action radius, card radius and padding, menu item height and radius, collection gap, list-row height and minimum target size. Viewports may override the system font and icon treatment independently, which is essential for profiles such as the retro mobile/desktop pair.

## Design rules

- Do not hard-code colors, corner radii, text sizes or spacing in shared components. Consume semantic tokens.
- Keep product-specific layout and behavior in the host app. Only the reusable visual grammar belongs here.
- Use `DesignTarget` for responsive presentation, never a product name.
- Use system fonts by default when the target platform provides an appropriate native family. A requested font family is a fallback hint, not a guarantee that the font exists.
- Translucency and blur are reserved for functional layers; avoid putting all content on glass.
- Keep minimum touch targets larger on mobile than desktop.
- Keep profile identity consistent across the suite while allowing each app to compose its own controls.
- Font family and icon treatment are viewport tokens, not app-level switches. Always provide system fallbacks; never assume a font is installed or ship a proprietary system font with the package.

## Reference material

The profiles use platform-specific conventions drawn from:

- Samsung Internet menu and navigation customisation: https://www.samsung.com/ie/support/apps-services/how-can-i-change-the-default-position-of-the-menu-in-the-samsung-internet-app/
- Samsung Browser navigation and toolbar: https://www.samsung.com/us/support/answer/ANS10012955/
- Chrome address-bar placement: https://support.google.com/chrome/answer/14835450
- Chrome tab switcher: https://support.google.com/chrome/answer/2391819
- Apple toolbar and materials: https://developer.apple.com/design/human-interface-guidelines/toolbars and https://developer.apple.com/design/human-interface-guidelines/materials
- Material 3 tokens: https://m3.material.io/m3/pages/design-tokens
- Fluent 2 design tokens: https://fluent2.microsoft.design/design-tokens
- Edge vertical tabs: https://www.microsoft.com/en-us/edge/features/vertical-tabs

The package implements the reusable design grammar; it does not bundle proprietary logos, icon artwork, typefaces, or copied screenshots.
