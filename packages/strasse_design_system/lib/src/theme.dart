import 'package:flutter/material.dart';

import 'profile.dart';
import 'profiles.dart';

@immutable
class StrasseDesignTheme extends ThemeExtension<StrasseDesignTheme> {
  final DesignProfile profile;
  final DesignPalette palette;
  final DesignViewport viewport;
  final DesignTarget target;
  final Brightness brightness;

  const StrasseDesignTheme({
    required this.profile,
    required this.palette,
    required this.viewport,
    required this.target,
    required this.brightness,
  });

  @override
  StrasseDesignTheme copyWith({
    DesignProfile? profile,
    DesignPalette? palette,
    DesignViewport? viewport,
    DesignTarget? target,
    Brightness? brightness,
  }) =>
      StrasseDesignTheme(
        profile: profile ?? this.profile,
        palette: palette ?? this.palette,
        viewport: viewport ?? this.viewport,
        target: target ?? this.target,
        brightness: brightness ?? this.brightness,
      );

  @override
  StrasseDesignTheme lerp(
    covariant StrasseDesignTheme? other,
    double t,
  ) {
    if (other == null) return this;
    final useOtherDiscreteTokens = t >= 0.5;
    return StrasseDesignTheme(
      profile: useOtherDiscreteTokens ? other.profile : profile,
      palette: palette.lerp(other.palette, t),
      viewport: useOtherDiscreteTokens ? other.viewport : viewport,
      target: useOtherDiscreteTokens ? other.target : target,
      brightness: useOtherDiscreteTokens ? other.brightness : brightness,
    );
  }
}

class StrasseDesignSystem {
  StrasseDesignSystem._();

  static final Map<String, DesignProfile> profiles =
      Map<String, DesignProfile>.unmodifiable(strasseDesignProfiles);

  static const Map<String, String> aliases = {
    'safari': 'ios',
    'chrome': 'material',
    'edge': 'fluent',
    'material-you': 'material',
  };

  static DesignProfile profile(String id) {
    final normalized = aliases[id.trim().toLowerCase()] ?? id.trim().toLowerCase();
    return profiles[normalized] ?? profiles['strasse']!;
  }

  static StrasseDesignTheme tokens({
    String profileId = 'strasse',
    required Brightness brightness,
    required DesignTarget target,
    bool safariLiquidGlass = false,
    bool safariDesktopLiquidGlass = false,
  }) {
    final selected = profile(profileId);
    var viewport = selected.viewportFor(target);
    if (selected.id == 'ios' && target == DesignTarget.desktop) {
      if (safariDesktopLiquidGlass) {
        viewport = viewport.copyWith(
          surfaceTreatment: SurfaceTreatment.liquid,
          overlayOpacity: 0.72,
          blurSigma: 28,
          usesFloatingControls: true,
        );
      }
    } else if (selected.id == 'ios' && safariLiquidGlass) {
      viewport = viewport.copyWith(
        surfaceTreatment: SurfaceTreatment.liquid,
        overlayOpacity: target == DesignTarget.mobile ? 0.82 : 0.84,
        blurSigma: target == DesignTarget.mobile ? 24 : 20,
        usesFloatingControls: true,
      );
    }
    return StrasseDesignTheme(
      profile: selected,
      palette: selected.paletteFor(brightness),
      viewport: viewport,
      target: target,
      brightness: brightness,
    );
  }

  static ThemeData themeData({
    String profileId = 'strasse',
    required Brightness brightness,
    required DesignTarget target,
    bool highContrast = false,
    bool amoled = false,
    bool safariLiquidGlass = false,
    bool safariDesktopLiquidGlass = false,
  }) {
    final tokens = tokensFor(
      profileId: profileId,
      brightness: brightness,
      target: target,
      amoled: amoled,
      highContrast: highContrast,
      safariLiquidGlass: safariLiquidGlass,
      safariDesktopLiquidGlass: safariDesktopLiquidGlass,
    );
    final profile = tokens.profile;
    final palette = tokens.palette;
    final viewport = tokens.viewport;
    final geometry = profile.geometry;
    final type = profile.typography;
    final scheme = palette.toColorScheme(brightness);

    final baseTextTheme = brightness == Brightness.dark
        ? Typography.material2021().white
        : Typography.material2021().black;
    final textTheme = baseTextTheme.copyWith(
          displayLarge: TextStyle(
            fontSize: type.displaySize,
            fontWeight: type.strong,
            letterSpacing: type.letterSpacing,
            height: type.lineHeight,
            color: palette.text,
          ),
          headlineMedium: TextStyle(
            fontSize: type.headlineSize,
            fontWeight: type.strong,
            letterSpacing: type.letterSpacing,
            height: type.lineHeight,
            color: palette.text,
          ),
          titleLarge: TextStyle(
            fontSize: type.titleSize,
            fontWeight: type.strong,
            letterSpacing: type.letterSpacing,
            height: type.lineHeight,
            color: palette.text,
          ),
          bodyLarge: TextStyle(
            fontSize: type.bodySize + 1,
            fontWeight: type.regular,
            height: type.lineHeight,
            color: palette.text,
          ),
          bodyMedium: TextStyle(
            fontSize: type.bodySize,
            fontWeight: type.regular,
            height: type.lineHeight,
            color: palette.text,
          ),
          labelLarge: TextStyle(
            fontSize: type.labelSize,
            fontWeight: type.medium,
            letterSpacing: type.letterSpacing,
            color: palette.text,
          ),
        );

    final appBar = AppBarTheme(
      backgroundColor: palette.toolbar,
      foregroundColor: palette.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: viewport.toolbarHeight,
      centerTitle: profileId == 'ios' && target != DesignTarget.desktop,
      titleTextStyle: textTheme.titleLarge,
    );

    final input = InputDecorationTheme(
      filled: true,
      fillColor: palette.surfaceSunken,
      isDense: viewport.usesCompactChrome,
      contentPadding: EdgeInsets.symmetric(
        horizontal: profile.spacing.lg,
        vertical: viewport.usesCompactChrome
            ? profile.spacing.sm
            : profile.spacing.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(viewport.searchFieldRadius),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(viewport.searchFieldRadius),
        borderSide: BorderSide(
          color: palette.border,
          width: geometry.borderHairline,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          profileId == 'material' ? geometry.radiusPill : geometry.radiusMedium,
        ),
        borderSide: BorderSide(
          color: palette.focus,
          width: geometry.focusRingWidth,
        ),
      ),
    );

    return ThemeData(
      useMaterial3: profileId != 'retro',
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.canvas,
      canvasColor: palette.surface,
      dividerColor: palette.divider,
      fontFamily: viewport.fontFamily ?? type.fontFamily,
      visualDensity: VisualDensity(
        horizontal: viewport.density,
        vertical: viewport.density,
      ),
      textTheme: textTheme,
      appBarTheme: appBar,
      inputDecorationTheme: input,
      listTileTheme: ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: profile.spacing.lg),
        minVerticalPadding: profile.spacing.sm,
        minLeadingWidth: viewport.toolbarIconSize + profile.spacing.sm,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(viewport.menuRadius),
        ),
        iconColor: palette.textSecondary,
        textColor: palette.text,
      ),
      cardTheme: CardThemeData(
        color: palette.surfaceRaised,
        elevation: viewport.panelElevation,
        shadowColor: Colors.black.withOpacity(
          brightness == Brightness.dark ? 0.24 : 0.08,
        ),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.all(profile.spacing.xs),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(viewport.cardRadius),
          side: BorderSide(
            color: palette.border,
            width: geometry.borderHairline,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surfaceOverlay,
        modalBackgroundColor: palette.surfaceOverlay.withOpacity(
          viewport.overlayOpacity,
        ),
        elevation: viewport.panelElevation,
        modalElevation: viewport.panelElevation + 2,
        surfaceTintColor: Colors.transparent,
        showDragHandle: target != DesignTarget.desktop &&
            viewport.menuPresentation == MenuPresentation.bottomSheet,
        dragHandleColor: palette.textMuted.withOpacity(0.7),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(viewport.panelRadius),
          ),
          side: BorderSide(
            color: palette.border,
            width: geometry.borderHairline,
          ),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dividerTheme: DividerThemeData(
        color: palette.divider,
        thickness: geometry.borderHairline,
        space: profile.spacing.xs,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.onAccent
              : palette.surfaceRaised,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.accent
              : palette.surfaceSunken,
        ),
      ),
      extensions: [tokens],
      splashFactory: profileId == 'retro'
          ? InkRipple.splashFactory
          : InkSparkle.splashFactory,
    );
  }

  static StrasseDesignTheme tokensFor({
    String profileId = 'strasse',
    required Brightness brightness,
    required DesignTarget target,
    bool highContrast = false,
    bool amoled = false,
    bool safariLiquidGlass = false,
    bool safariDesktopLiquidGlass = false,
  }) {
    final base = tokens(
      profileId: profileId,
      brightness: brightness,
      target: target,
      safariLiquidGlass: safariLiquidGlass,
      safariDesktopLiquidGlass: safariDesktopLiquidGlass,
    );
    var palette = base.palette;
    if (amoled && brightness == Brightness.dark) {
      palette = DesignPalette(
        accent: palette.accent,
        accentSecondary: palette.accentSecondary,
        onAccent: palette.onAccent,
        canvas: Colors.black,
        surface: Colors.black,
        surfaceRaised: const Color(0xFF111111),
        surfaceSunken: const Color(0xFF080808),
        surfaceOverlay: const Color(0xFF181818),
        text: palette.text,
        textSecondary: palette.textSecondary,
        textMuted: palette.textMuted,
        border: const Color(0xFF292929),
        divider: const Color(0xFF202020),
        focus: palette.focus,
        positive: palette.positive,
        warning: palette.warning,
        danger: palette.danger,
        selection: palette.selection,
        toolbar: Colors.black,
        toolbarSecondary: const Color(0xFF101010),
        activeControl: palette.activeControl,
        inactiveControl: palette.inactiveControl,
      );
    }
    if (highContrast) {
      palette = DesignPalette(
        accent: palette.accent,
        accentSecondary: palette.accentSecondary,
        onAccent: palette.onAccent,
        canvas: palette.canvas,
        surface: palette.surface,
        surfaceRaised: palette.surfaceRaised,
        surfaceSunken: palette.surfaceSunken,
        surfaceOverlay: palette.surfaceOverlay,
        text: brightness == Brightness.dark ? Colors.white : Colors.black,
        textSecondary: palette.text,
        textMuted: palette.textSecondary,
        border: brightness == Brightness.dark ? Colors.white70 : Colors.black87,
        divider: brightness == Brightness.dark ? Colors.white54 : Colors.black54,
        focus: palette.accent,
        positive: palette.positive,
        warning: palette.warning,
        danger: palette.danger,
        selection: palette.selection,
        toolbar: palette.toolbar,
        toolbarSecondary: palette.toolbarSecondary,
        activeControl: palette.activeControl,
        inactiveControl: palette.inactiveControl,
      );
    }
    return base.copyWith(palette: palette);
  }
}
