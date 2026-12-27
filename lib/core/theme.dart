import 'package:flutter/material.dart';
import 'package:strasse_design_system/strasse_design_system.dart';

/// Compatibility colors used by legacy StrasseBrowser surfaces.
/// New shared components should consume StrasseDesignTheme tokens instead.
class StrasseColors {
  static const blue = Color(0xFF4D9CFF);
  static const mobileBgLight = Color(0xFFF2F2F7);
  static const mobileBgDark = Color(0xFF0B0D12);
  static const secretBg = Color(0xFF0B0D12);
  static const secretAccent = Color(0xFF52C7E8);
  static const secretSurface = Color(0xFF151922);
  static const violet = Color(0xFF7546B8);
  static const violetDeep = Color(0xFF3B2A50);
  static const toolbarLight = Color(0xFFFBF9FD);
  static const stripLight = Color(0xFFF0ECF4);
  static const toolbarDark = Color(0xFF211E28);
  static const stripDark = Color(0xFF17151D);
  static const desktopPageLight = Color(0xFFF6F3F8);
  static const desktopPageDark = Color(0xFF17151D);
  static const desktopTabLight = Color(0xFFFFFFFF);
  static const desktopTabDark = Color(0xFF302A38);
  static const desktopFieldLight = Color(0xFFF1EDF5);
  static const desktopFieldDark = Color(0xFF302B37);
  static const desktopAccentLight = Color(0xFF7546B8);
  static const desktopAccentDark = Color(0xFFBBA3E9);
  static const pink = Color(0xFFFF5C93);
  static const orange = Color(0xFFFF9F43);
}

/// Accent presets are optional overrides of a profile's semantic accent.
const Map<String, (String, int?)> kThemePresets = {
  'default': ('Par défaut', null),
  'ocean': ('Océan', 0xFF0A84FF),
  'forest': ('Forêt', 0xFF2BB673),
  'rose': ('Rose', 0xFFE5487E),
  'sunset': ('Coucher de soleil', 0xFFFF7A33),
  'graphite': ('Graphite', 0xFF6B7280),
};

/// Builds an application-agnostic visual profile for a target viewport.
///
/// Keep product-specific layout in the host app. A browser, mail client, map,
/// or messaging app can all consume the same profile and shared primitives.
ThemeData strasseUiTheme(
  Brightness brightness,
  String themeId, {
  required bool desktop,
  bool amoled = false,
}) {
  final target = desktop ? DesignTarget.desktop : DesignTarget.mobile;
  return StrasseDesignSystem.themeData(
    profileId: themeId,
    brightness: brightness,
    target: target,
    amoled: amoled,
  );
}

/// Applies the legacy surface contract without changing the selected profile.
ThemeData _withLegacyPalette(
  ThemeData base, {
  Color? canvas,
  Color? surface,
  Color? accent,
  Color? toolbar,
  Color? toolbarSecondary,
}) {
  final tokens = base.extension<StrasseDesignTheme>();
  if (tokens == null) {
    return base.copyWith(
      scaffoldBackgroundColor: canvas,
      canvasColor: surface,
    );
  }

  final current = tokens.palette;
  final palette = DesignPalette(
    accent: accent ?? current.accent,
    accentSecondary: current.accentSecondary,
    onAccent: current.onAccent,
    canvas: canvas ?? current.canvas,
    surface: surface ?? current.surface,
    surfaceRaised: current.surfaceRaised,
    surfaceSunken: current.surfaceSunken,
    surfaceOverlay: current.surfaceOverlay,
    text: current.text,
    textSecondary: current.textSecondary,
    textMuted: current.textMuted,
    border: current.border,
    divider: current.divider,
    focus: accent ?? current.focus,
    positive: current.positive,
    warning: current.warning,
    danger: current.danger,
    selection: current.selection,
    toolbar: toolbar ?? current.toolbar,
    toolbarSecondary: toolbarSecondary ?? current.toolbarSecondary,
    activeControl: accent ?? current.activeControl,
    inactiveControl: current.inactiveControl,
  );
  return base.copyWith(
    colorScheme: palette.toColorScheme(tokens.brightness),
    scaffoldBackgroundColor: palette.canvas,
    canvasColor: palette.surface,
    dividerColor: palette.divider,
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: palette.toolbar,
    ),
    extensions: [tokens.copyWith(palette: palette)],
  );
}

/// Legacy convenience wrappers retained for existing screens.
ThemeData mobileTheme(Brightness brightness, {bool secret = false}) {
  if (secret) {
    final scheme = ColorScheme.fromSeed(
      seedColor: StrasseColors.secretAccent,
      brightness: Brightness.dark,
    ).copyWith(
      surface: StrasseColors.secretBg,
      primary: StrasseColors.secretAccent,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: StrasseColors.secretBg,
      canvasColor: StrasseColors.secretBg,
      dividerColor: Colors.white12,
      appBarTheme: const AppBarTheme(
        backgroundColor: StrasseColors.secretBg,
        elevation: 0,
      ),
    );
  }

  final isDark = brightness == Brightness.dark;
  final base = strasseUiTheme(
    brightness,
    'strasse',
    desktop: false,
  );
  return _withLegacyPalette(
    base,
    canvas: isDark ? StrasseColors.mobileBgDark : StrasseColors.mobileBgLight,
    accent: StrasseColors.blue,
  );
}

ThemeData desktopTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final base = strasseUiTheme(
    brightness,
    'strasse',
    desktop: true,
  );
  return _withLegacyPalette(
    base,
    canvas: isDark ? StrasseColors.desktopPageDark : StrasseColors.desktopPageLight,
    surface: isDark ? StrasseColors.toolbarDark : StrasseColors.toolbarLight,
    accent: isDark ? StrasseColors.desktopAccentDark : StrasseColors.desktopAccentLight,
    toolbar: isDark ? StrasseColors.toolbarDark : StrasseColors.toolbarLight,
    toolbarSecondary: isDark ? StrasseColors.stripDark : StrasseColors.stripLight,
  );
}

ThemeData withAccent(
  ThemeData base,
  Brightness brightness,
  int? seed, {
  bool amoled = false,
}) {
  var result = base;
  final current = base.extension<StrasseDesignTheme>();
  if (seed != null) {
    final accent = Color(seed);
    final palette = current?.palette;
    final scheme = base.colorScheme.copyWith(
      primary: accent,
      secondary: accent,
    );
    result = base.copyWith(colorScheme: scheme);
    if (current != null && palette != null) {
      final updatedPalette = DesignPalette(
        accent: accent,
        accentSecondary: palette.accentSecondary,
        onAccent: palette.onAccent,
        canvas: palette.canvas,
        surface: palette.surface,
        surfaceRaised: palette.surfaceRaised,
        surfaceSunken: palette.surfaceSunken,
        surfaceOverlay: palette.surfaceOverlay,
        text: palette.text,
        textSecondary: palette.textSecondary,
        textMuted: palette.textMuted,
        border: palette.border,
        divider: palette.divider,
        focus: accent,
        positive: palette.positive,
        warning: palette.warning,
        danger: palette.danger,
        selection: palette.selection,
        toolbar: palette.toolbar,
        toolbarSecondary: palette.toolbarSecondary,
        activeControl: accent,
        inactiveControl: palette.inactiveControl,
      );
      result = result.copyWith(
        extensions: [current.copyWith(palette: updatedPalette)],
      );
    }
  }

  if (amoled && brightness == Brightness.dark) {
    final extension = result.extension<StrasseDesignTheme>();
    final palette = extension?.palette;
    result = result.copyWith(
      scaffoldBackgroundColor: Colors.black,
      canvasColor: Colors.black,
      colorScheme: result.colorScheme.copyWith(
        surface: Colors.black,
        surfaceContainerLowest: Colors.black,
        surfaceContainerLow: const Color(0xFF080808),
        surfaceContainer: const Color(0xFF101010),
        surfaceContainerHigh: const Color(0xFF141414),
        surfaceContainerHighest: const Color(0xFF1A1A1A),
      ),
      appBarTheme: result.appBarTheme.copyWith(
        backgroundColor: Colors.black,
      ),
    );
    if (extension != null && palette != null) {
      final amoledPalette = DesignPalette(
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
      result = result.copyWith(
        extensions: [extension.copyWith(palette: amoledPalette)],
      );
    }
  }

  return result;
}
