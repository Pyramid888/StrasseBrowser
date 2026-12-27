# Browser-reference implementation matrix

This document records the concrete browser UI references behind the six visual profiles. It is intentionally separate from the shared token package: the package contains generic tokens and primitives, while each host app maps its own controls onto those primitives.

A profile is not a screenshot skin. It defines a visual grammar for surfaces, controls, typography, spacing, motion and navigation placement. Browser-specific widgets live in the host app and consume that grammar.

## 1. Samsung Internet / One UI

### Mobile reference

Use the supplied Samsung Internet screenshots as the primary shape and hierarchy reference. The current Samsung support material documents the main navigation controls and menu customization:

- The browser's upper region contains the current page identity and address/search field.
- The lower navigation row exposes back, forward, home, assist, bookmarks, tabs and menu controls.
- The More menu can be customized and reordered from Layout and menus.
- The tab overview is a distinct interaction surface, not a generic dialog.
- Settings are grouped as clear categories with large, separated cards and thin dividers.
- The One UI 8-era menu treatment uses larger, more spaced icon groups; menu customization separates menu actions, toolbar actions and available actions.

Implementation target:
- A lower-reach navigation cluster on mobile.
- A distinct address/search surface.
- A translucent or sheet-like menu with separated action groups.
- Large section titles and high whitespace in settings.
- Large rounded cards, subtle dividers, no heavy card shadows.
- A configurable toolbar/menu arrangement.

### Desktop reference

Use the user-supplied Windows screenshots as the first reference for StrasseBrowser's desktop Samsung profile. Preserve a desktop-specific browser frame rather than scaling the mobile layout:
- horizontal tabs at the top;
- navigation and address controls grouped into a compact toolbar;
- a separate favorites row when enabled;
- vertical or flyout main menu;
- two-column settings with category navigation on the left;
- a new-tab dashboard with grouped shortcuts and a wide search field.

The mobile and desktop profiles share colors, type scale, spacing logic and icon language, but not identical component placement.

Sources:
- https://www.samsung.com/us/support/answer/ANS10012955/
- https://www.samsung.com/us/support/answer/ANS10012961/
- https://www.samsung.com/ie/support/apps-services/how-can-i-change-the-default-position-of-the-menu-in-the-samsung-internet-app/
- https://www.samsung.com/us/apps/one-ui/features/4-1-1/
- https://samsunginternet.github.io/samsung-internet-for-power-users/
- https://www.sammobile.com/news/samsung-internet-new-design-for-one-ui-8-5-leaks/

## 2. Safari / Apple platforms

### iPhone and iPad

Safari's current iPhone layouts explicitly distinguish Compact, Bottom and Top tab layouts. The profile must therefore keep address/navigation placement as a viewport-level choice instead of baking it into app screens.

- Compact puts the tab/address controls into a condensed bar.
- Bottom gives the lower navigation area a fuller toolbar treatment.
- Top keeps the field above page content while the remaining controls stay accessible.
- The tab overview and tab groups have a dedicated visual state.
- Functional controls may float on a translucent material layer; page content should remain on a standard content surface.

### macOS

- The toolbar belongs to the window's top frame or integrates into the title bar.
- Tabs may be separate or compact.
- The sidebar is a first-class navigation surface, not a temporary menu.
- Toolbar customization and favorite/status bars are distinct from the tab strip.
- Use native-feeling system typography and restrained control chrome.

Sources:
- https://support.apple.com/en-ie/guide/iphone/ipha9ffea1a3/ios
- https://support.apple.com/guide/safari/customize-the-safari-window-ibrw1012/mac
- https://developer.apple.com/design/human-interface-guidelines/materials
- https://developer.apple.com/design/human-interface-guidelines/toolbars
- https://developer.apple.com/design/human-interface-guidelines/sidebars

## 3. Chrome / Material You

### Android

- The address bar can be placed at the top or bottom.
- Tab switching includes a searchable tab overview and group handling.
- The tab overview, tab groups and normal page view are separate visual states.
- Use Material tonal surfaces, a strong shape system and an expressive but disciplined type scale.

### Desktop

- Horizontal tab strip.
- Address/omnibox area and toolbar actions in a compact top frame.
- Toolbar actions can be pinned, removed and reordered.
- New Tab has a separate customization surface and shortcuts.

The profile should feel like Chrome through its component geometry, tonal surface hierarchy, address-field treatment, tab strip and menu layout—not simply through a blue accent.

Sources:
- https://support.google.com/chrome/answer/14835450
- https://support.google.com/chrome/answer/2391819
- https://m3.material.io/m3/pages/design-tokens
- https://developer.android.com/develop/ui/compose/designsystems/material3

## 4. Edge / Fluent

### Mobile

- The tab window has a dedicated numbered-tab entry point.
- Tabs can be opened, closed and swiped away from the tab overview.
- Menu actions are grouped and configurable.
- The mobile FAQ documents the page, home-page, search-engine and tab-management behavior.
- Do not assume the desktop side-navigation layout is used on mobile.

### Desktop

- Horizontal tabs are supported.
- Vertical tabs move the tab collection into a side pane.
- The vertical pane can be collapsed/unpinned and expanded on hover.
- Tab groups and pinned tabs are part of the visual model.
- Fluent uses semantic design tokens for color, typography, spacing, radius, stroke and animation; Acrylic is a functional material, not a universal background.

Sources:
- https://support.microsoft.com/en-us/edge/microsoft-edge-for-mobile-faqs
- https://www.microsoft.com/en-us/edge/features/vertical-tabs
- https://fluent2.microsoft.design/design-tokens

## 5. Rétro: Safari iOS 6 / Internet Explorer 8 Aero

This profile intentionally contains two historically different viewport presentations.

### iOS 6 Safari

- Address field in the upper title area.
- Classic bottom navigation controls: back, forward, share, bookmarks/reading-list and tabs.
- The tab view resembles a stack of open pages.
- Browser chrome uses glossy, beveled controls and restrained gradients.
- Landscape full-screen mode hides most chrome and leaves a minimal set of translucent navigation controls.

### Windows 7 Internet Explorer 8

- Aero glass title/window frame.
- Traditional back/forward and address/search toolbar.
- Horizontal tab strip.
- Favorites bar and command bar are separate, configurable rows.
- Classic menu entries and compact beveled controls.
- Desktop density is significantly tighter than the iOS 6 mobile presentation.

Sources:
- https://cdsassets.apple.com/live/6GJYWVAV/user/ma1658_iphone_ios6_user_guide.pdf#page=55
- https://www.macworld.com/article/219156/hands-on-with-ios-6-safari.html
- https://blogs.windows.com/windowsexperience/2008/08/29/customize-ie8-beta-2-to-fit-your-needs/
- https://www.sciencedirect.com/topics/computer-science/default-web-browser

## 6. Strasse

Strasse is an original identity, not a blend of the five reference browsers:
- quiet neutral canvas;
- petroleum-blue/green accent language;
- clear semantic hierarchy;
- consistent icon tile geometry;
- restrained depth and surface contrast;
- compact but comfortable desktop controls;
- mobile spacing that respects thumb reach and small screens.

## Fidelity and measurement

The values in the package are logical Flutter layout units, not fixed physical pixels. Actual rendering changes with display scale, accessibility text sizing, OS font availability, window dimensions and system material behavior. The goal is to reproduce the recognizable component construction and hierarchy while allowing native accessibility and layout adaptation; it is not honest to claim pixel-identical rendering on every device.

The comparison checklist for each future visual review is:
1. toolbar height and grouping;
2. address/search field position, radius and internal spacing;
3. tab strip / tab overview shape and density;
4. menu hierarchy, alignment, item height and backdrop;
5. settings section hierarchy and row spacing;
6. typography scale, weight and line-height;
7. icon stroke/fill language and optical alignment;
8. focus, hover, pressed, selected and disabled states;
9. animation duration and easing;
10. dark-mode surfaces, borders and contrast.


## Visual reference catalogue

The expanded screenshot/source inventory is maintained in [browser-visual-reference-catalogue.md](browser-visual-reference-catalogue.md). It separates phone, tablet and desktop evidence and records which UI states are actually visible in each source. Do not treat a vendor feature page as proof of a particular release's exact pixel geometry.

## Source-grounded implementation constraints

These constraints were added after reviewing vendor support material and actual interface captures:

- **Samsung Internet mobile:** preserve the browser's distinct top address/page region and lower action toolbar; menu customization is a first-class screen; tab overview must support the documented grid/list/stack presentation variants; Secret mode needs a visibly distinct active state. Desktop is a separate frame with horizontal tabs and a wide new-tab dashboard.
- **Safari mobile:** the address/tab presentation is a mode-dependent layout, not a single hard-coded bar. Start Page, tab overview, tab groups, private browsing and the Page menu are separate states. macOS uses a real sidebar and a desktop toolbar rather than a scaled phone menu.
- **Chrome Android:** address-bar position and bottom toolbar are separate settings. The tab grid, tab groups, Incognito state, overflow menu, and site settings each need their own component composition. Desktop tab search and tab-strip presentation remain desktop-only.
- **Edge mobile:** keep the bottom action surface, numbered tab entry point, InPrivate state and Collections drawer distinct. Desktop vertical tabs, sidebar and split-screen are independent window-level layouts, not mobile menu variants.
- **Retro profile:** Safari iOS 6 mobile and IE8 Aero desktop are intentionally different historical systems. Do not apply Aero glass to the iOS layout or iOS 6 bevels to the Windows frame. The available Apple iOS 6 manual documents the Safari controls; IE8 desktop sources document the browser frame and command bar.

## Acceptance criteria for visual implementation

A profile is not accepted based on palette similarity alone. The target must reproduce the source-specific component order, geometry, density, icon treatment, toolbar location, menu shape, tab overview, and distinct settings/navigation states. Every implementation screenshot should be recorded with profile ID, platform, viewport dimensions, brightness, and reference source. Unsupported or unverified screens must remain explicitly unverified rather than being presented as exact replicas.
