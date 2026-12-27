import 'package:flutter/material.dart';

enum DesignTarget { mobile, tablet, desktop }

enum SurfaceTreatment {
  solid,
  translucent,
  acrylic,
  liquid,
  skeuomorphic,
}

enum NavigationPlacement { bottom, top, side, integrated }

enum CollectionPresentation {
  cards,
  horizontalStrip,
  verticalList,
  layeredStack,
}

enum IconTreatment { outline, roundedFilled, duotone, fluent, softRounded, skeuomorphic }

enum MenuPresentation {
  bottomSheet,
  popover,
  commandSurface,
  classicMenu,
}

@immutable
class DesignPalette {
  final Color accent;
  final Color accentSecondary;
  final Color onAccent;
  final Color canvas;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceSunken;
  final Color surfaceOverlay;
  final Color text;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color divider;
  final Color focus;
  final Color positive;
  final Color warning;
  final Color danger;
  final Color selection;
  final Color toolbar;
  final Color toolbarSecondary;
  final Color activeControl;
  final Color inactiveControl;

  const DesignPalette({
    required this.accent,
    required this.accentSecondary,
    required this.onAccent,
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.surfaceOverlay,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.divider,
    required this.focus,
    required this.positive,
    required this.warning,
    required this.danger,
    required this.selection,
    required this.toolbar,
    required this.toolbarSecondary,
    required this.activeControl,
    required this.inactiveControl,
  });

  DesignPalette lerp(DesignPalette other, double t) => DesignPalette(
        accent: Color.lerp(accent, other.accent, t)!,
        accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
        onAccent: Color.lerp(onAccent, other.onAccent, t)!,
        canvas: Color.lerp(canvas, other.canvas, t)!,
        surface: Color.lerp(surface, other.surface, t)!,
        surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
        surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
        surfaceOverlay: Color.lerp(surfaceOverlay, other.surfaceOverlay, t)!,
        text: Color.lerp(text, other.text, t)!,
        textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
        textMuted: Color.lerp(textMuted, other.textMuted, t)!,
        border: Color.lerp(border, other.border, t)!,
        divider: Color.lerp(divider, other.divider, t)!,
        focus: Color.lerp(focus, other.focus, t)!,
        positive: Color.lerp(positive, other.positive, t)!,
        warning: Color.lerp(warning, other.warning, t)!,
        danger: Color.lerp(danger, other.danger, t)!,
        selection: Color.lerp(selection, other.selection, t)!,
        toolbar: Color.lerp(toolbar, other.toolbar, t)!,
        toolbarSecondary: Color.lerp(toolbarSecondary, other.toolbarSecondary, t)!,
        activeControl: Color.lerp(activeControl, other.activeControl, t)!,
        inactiveControl: Color.lerp(inactiveControl, other.inactiveControl, t)!,
      );

  ColorScheme toColorScheme(Brightness brightness) {
    final base = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    );
    return base.copyWith(
      primary: accent,
      onPrimary: onAccent,
      secondary: accentSecondary,
      onSecondary: onAccent,
      surface: surface,
      onSurface: text,
      surfaceContainerLowest: canvas,
      surfaceContainerLow: surfaceSunken,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceRaised,
      surfaceContainerHighest: surfaceOverlay,
      outline: border,
      outlineVariant: divider,
      error: danger,
      onError: onAccent,
    );
  }
}

@immutable
class DesignGeometry {
  final double radiusNone;
  final double radiusSmall;
  final double radiusMedium;
  final double radiusLarge;
  final double radiusExtraLarge;
  final double radiusPill;
  final double borderHairline;
  final double borderStandard;
  final double focusRingWidth;

  const DesignGeometry({
    required this.radiusNone,
    required this.radiusSmall,
    required this.radiusMedium,
    required this.radiusLarge,
    required this.radiusExtraLarge,
    required this.radiusPill,
    required this.borderHairline,
    required this.borderStandard,
    required this.focusRingWidth,
  });
}

@immutable
class DesignSpacing {
  final double unit;
  final double xxs;
  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double xxl;
  final double section;

  const DesignSpacing({
    required this.unit,
    required this.xxs,
    required this.xs,
    required this.sm,
    required this.md,
    required this.lg,
    required this.xl,
    required this.xxl,
    required this.section,
  });

  factory DesignSpacing.fromUnit(double unit) => DesignSpacing(
        unit: unit,
        xxs: unit * 0.5,
        xs: unit,
        sm: unit * 1.5,
        md: unit * 2,
        lg: unit * 3,
        xl: unit * 4,
        xxl: unit * 6,
        section: unit * 8,
      );
}

@immutable
class DesignTypography {
  final String? fontFamily;
  final String? monospaceFamily;
  final double displaySize;
  final double headlineSize;
  final double titleSize;
  final double bodySize;
  final double labelSize;
  final double captionSize;
  final FontWeight regular;
  final FontWeight medium;
  final FontWeight strong;
  final double letterSpacing;
  final double lineHeight;

  const DesignTypography({
    required this.fontFamily,
    required this.monospaceFamily,
    required this.displaySize,
    required this.headlineSize,
    required this.titleSize,
    required this.bodySize,
    required this.labelSize,
    required this.captionSize,
    required this.regular,
    required this.medium,
    required this.strong,
    required this.letterSpacing,
    required this.lineHeight,
  });
}

@immutable
class DesignMotion {
  final Duration fast;
  final Duration standard;
  final Duration emphasized;
  final Curve standardCurve;
  final Curve emphasizedCurve;

  const DesignMotion({
    required this.fast,
    required this.standard,
    required this.emphasized,
    required this.standardCurve,
    required this.emphasizedCurve,
  });
}

@immutable
class DesignViewport {
  final NavigationPlacement navigationPlacement;
  final CollectionPresentation collectionPresentation;
  final MenuPresentation menuPresentation;
  final SurfaceTreatment surfaceTreatment;
  final IconTreatment iconTreatment;
  final String? fontFamily;
  final String? monospaceFamily;
  final double controlHeight;
  final double toolbarHeight;
  final double toolbarIconSize;
  final double toolbarItemGap;
  final double searchFieldHeight;
  final double searchFieldRadius;
  final double actionButtonRadius;
  final double cardRadius;
  final double cardPadding;
  final double menuItemHeight;
  final double menuRadius;
  final double collectionItemHeight;
  final double collectionGap;
  final double collectionRadius;
  final double listRowHeight;
  final double minimumTapTarget;
  final double contentInset;
  final double panelRadius;
  final double panelElevation;
  final double overlayOpacity;
  final double blurSigma;
  final double density;
  final bool usesLargeSectionTitles;
  final bool usesFloatingControls;
  final bool usesCompactChrome;

  const DesignViewport({
    required this.navigationPlacement,
    required this.collectionPresentation,
    required this.menuPresentation,
    required this.surfaceTreatment,
    required this.iconTreatment,
    required this.fontFamily,
    required this.monospaceFamily,
    required this.controlHeight,
    required this.toolbarHeight,
    required this.toolbarIconSize,
    required this.toolbarItemGap,
    required this.searchFieldHeight,
    required this.searchFieldRadius,
    required this.actionButtonRadius,
    required this.cardRadius,
    required this.cardPadding,
    required this.menuItemHeight,
    required this.menuRadius,
    required this.collectionItemHeight,
    required this.collectionGap,
    required this.collectionRadius,
    required this.listRowHeight,
    required this.minimumTapTarget,
    required this.contentInset,
    required this.panelRadius,
    required this.panelElevation,
    required this.overlayOpacity,
    required this.blurSigma,
    required this.density,
    required this.usesLargeSectionTitles,
    required this.usesFloatingControls,
    required this.usesCompactChrome,
  });

  DesignViewport copyWith({
    SurfaceTreatment? surfaceTreatment,
    double? overlayOpacity,
    double? blurSigma,
    bool? usesFloatingControls,
  }) => DesignViewport(
        navigationPlacement: navigationPlacement,
        collectionPresentation: collectionPresentation,
        menuPresentation: menuPresentation,
        surfaceTreatment: surfaceTreatment ?? this.surfaceTreatment,
        iconTreatment: iconTreatment,
        fontFamily: fontFamily,
        monospaceFamily: monospaceFamily,
        controlHeight: controlHeight,
        toolbarHeight: toolbarHeight,
        toolbarIconSize: toolbarIconSize,
        toolbarItemGap: toolbarItemGap,
        searchFieldHeight: searchFieldHeight,
        searchFieldRadius: searchFieldRadius,
        actionButtonRadius: actionButtonRadius,
        cardRadius: cardRadius,
        cardPadding: cardPadding,
        menuItemHeight: menuItemHeight,
        menuRadius: menuRadius,
        collectionItemHeight: collectionItemHeight,
        collectionGap: collectionGap,
        collectionRadius: collectionRadius,
        listRowHeight: listRowHeight,
        minimumTapTarget: minimumTapTarget,
        contentInset: contentInset,
        panelRadius: panelRadius,
        panelElevation: panelElevation,
        overlayOpacity: overlayOpacity ?? this.overlayOpacity,
        blurSigma: blurSigma ?? this.blurSigma,
        density: density,
        usesLargeSectionTitles: usesLargeSectionTitles,
        usesFloatingControls: usesFloatingControls ?? this.usesFloatingControls,
        usesCompactChrome: usesCompactChrome,
      );
}

@immutable
class DesignProfile {
  final String id;
  final String name;
  final String description;
  final DesignPalette light;
  final DesignPalette dark;
  final DesignGeometry geometry;
  final DesignSpacing spacing;
  final DesignTypography typography;
  final DesignMotion motion;
  final DesignViewport mobile;
  final DesignViewport tablet;
  final DesignViewport desktop;

  const DesignProfile({
    required this.id,
    required this.name,
    required this.description,
    required this.light,
    required this.dark,
    required this.geometry,
    required this.spacing,
    required this.typography,
    required this.motion,
    required this.mobile,
    required this.tablet,
    required this.desktop,
  });

  DesignPalette paletteFor(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  DesignViewport viewportFor(DesignTarget target) => switch (target) {
        DesignTarget.mobile => mobile,
        DesignTarget.tablet => tablet,
        DesignTarget.desktop => desktop,
      };
}
