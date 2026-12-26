import 'package:flutter/material.dart';

class StrasseColors {
  // Mobile (esprit One UI)
  static const blue = Color(0xFF4D9CFF);
  static const mobileBgLight = Color(0xFFF2F2F7);
  static const mobileBgDark = Color(0xFF0B0D12);
  static const secretBg = Color(0xFF0B0D12);
  static const secretAccent = Color(0xFF52C7E8);
  static const secretSurface = Color(0xFF151922);
  // Desktop (Firefox Nova-inspired): violet accents and soft, rounded surfaces.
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

ThemeData mobileTheme(Brightness b, {bool secret = false}) {
  if (secret) {
    final scheme = ColorScheme.fromSeed(seedColor: StrasseColors.secretAccent, brightness: Brightness.dark)
        .copyWith(surface: StrasseColors.secretBg, primary: StrasseColors.secretAccent);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: StrasseColors.secretBg,
      canvasColor: StrasseColors.secretBg,
      dividerColor: Colors.white12,
      appBarTheme: const AppBarTheme(backgroundColor: StrasseColors.secretBg, elevation: 0),
    );
  }
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: StrasseColors.blue, brightness: b).copyWith(
    primary: StrasseColors.blue,
    surface: dark ? StrasseColors.mobileBgDark : StrasseColors.mobileBgLight,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? StrasseColors.mobileBgDark : StrasseColors.mobileBgLight,
    canvasColor: dark ? StrasseColors.mobileBgDark : StrasseColors.mobileBgLight,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? StrasseColors.mobileBgDark : StrasseColors.mobileBgLight,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? StrasseColors.blue : null),
    ),
  );
}

ThemeData desktopTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: StrasseColors.violet,
    brightness: b,
  ).copyWith(
    primary: dark ? StrasseColors.desktopAccentDark : StrasseColors.desktopAccentLight,
    secondary: dark ? const Color(0xFFD4B3CF) : const Color(0xFF8A557E),
    surface: dark ? StrasseColors.toolbarDark : StrasseColors.toolbarLight,
    surfaceContainer: dark ? const Color(0xFF292530) : const Color(0xFFF1EDF5),
    surfaceContainerHigh: dark ? const Color(0xFF332E3B) : const Color(0xFFEAE5EF),
    surfaceContainerHighest: dark ? const Color(0xFF3B3544) : const Color(0xFFE3DCE9),
    outline: dark ? const Color(0xFF514A5A) : const Color(0xFFD9D1E0),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? StrasseColors.desktopPageDark : StrasseColors.desktopPageLight,
    canvasColor: dark ? StrasseColors.toolbarDark : StrasseColors.toolbarLight,
    dividerColor: dark ? Colors.white12 : Colors.black12,
    visualDensity: VisualDensity.compact,
    tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 500)),
  );
}

/// Thèmes de couleur : id -> (nom, couleur d'accent ou null = accent par défaut de la plateforme).
const Map<String, (String, int?)> kThemePresets = {
  'default': ('Par défaut', null),
  'ocean': ('Océan', 0xFF0A84FF),
  'forest': ('Forêt', 0xFF2BB673),
  'rose': ('Rose', 0xFFE5487E),
  'sunset': ('Coucher de soleil', 0xFFFF7A33),
  'graphite': ('Graphite', 0xFF6B7280),
};

ThemeData withAccent(ThemeData base, Brightness b, int? seed, {bool amoled = false}) {
  var t = base;
  if (seed != null) {
    final scheme = ColorScheme.fromSeed(seedColor: Color(seed), brightness: b);
    t = base.copyWith(colorScheme: scheme.copyWith(surface: base.colorScheme.surface));
  }
  if (amoled && b == Brightness.dark) {
    t = t.copyWith(
      scaffoldBackgroundColor: Colors.black,
      canvasColor: Colors.black,
      colorScheme: t.colorScheme.copyWith(surface: Colors.black, surfaceContainerHighest: const Color(0xFF16161A)),
      appBarTheme: t.appBarTheme.copyWith(backgroundColor: Colors.black),
    );
  }
  return t;
}



/// Complete visual identities shared by desktop, tablet and mobile surfaces.
/// The engine's webpage viewport is deliberately not themed by this layer.
ThemeData strasseUiTheme(
  Brightness brightness,
  String themeId, {
  required bool desktop,
}) {
  final dark = brightness == Brightness.dark;
  final style = switch (themeId) {
    'ios' => const _StrasseThemeStyle(
        seed: 0xFF0A84FF,
        lightBackground: 0xFFF2F2F7,
        darkBackground: 0xFF101014,
        lightSurface: 0xFFFFFFFF,
        darkSurface: 0xFF242429,
        lightAccent: 0xFF007AFF,
        darkAccent: 0xFF409CFF,
        radius: 22,
        density: -1,
      ),
    'material' => const _StrasseThemeStyle(
        seed: 0xFF6750A4,
        lightBackground: 0xFFF6F2FA,
        darkBackground: 0xFF14121A,
        lightSurface: 0xFFFFFBFF,
        darkSurface: 0xFF292532,
        lightAccent: 0xFF6750A4,
        darkAccent: 0xFFD0BCFF,
        radius: 26,
        density: 0,
      ),
    'oneui' => const _StrasseThemeStyle(
        seed: 0xFF3977D5,
        lightBackground: 0xFFF4F5F8,
        darkBackground: 0xFF111318,
        lightSurface: 0xFFFFFFFF,
        darkSurface: 0xFF232832,
        lightAccent: 0xFF3977D5,
        darkAccent: 0xFF8CB5FF,
        radius: 25,
        density: 0,
      ),
    'fluent' => const _StrasseThemeStyle(
        seed: 0xFF0078D4,
        lightBackground: 0xFFF3F5F7,
        darkBackground: 0xFF1B1B1B,
        lightSurface: 0xFFFFFFFF,
        darkSurface: 0xFF292929,
        lightAccent: 0xFF0067C0,
        darkAccent: 0xFF60CDFF,
        radius: 8,
        density: -2,
      ),
    'retro' => const _StrasseThemeStyle(
        seed: 0xFF2D75A8,
        lightBackground: 0xFFD6E2EE,
        darkBackground: 0xFF172A3C,
        lightSurface: 0xFFF8FBFF,
        darkSurface: 0xFF253E55,
        lightAccent: 0xFF176AA6,
        darkAccent: 0xFF83C3F2,
        radius: 7,
        density: -2,
      ),
    _ => const _StrasseThemeStyle(
        seed: 0xFF278F91,
        lightBackground: 0xFFF3F7F6,
        darkBackground: 0xFF101918,
        lightSurface: 0xFFFFFFFF,
        darkSurface: 0xFF202C2A,
        lightAccent: 0xFF167F78,
        darkAccent: 0xFF65CFC3,
        radius: 19,
        density: 0,
      ),
  };

  final background = Color(
    dark ? style.darkBackground : style.lightBackground,
  );
  final surface = Color(
    dark ? style.darkSurface : style.lightSurface,
  );
  final accent = Color(dark ? style.darkAccent : style.lightAccent);
  final radius = style.radius.toDouble();
  final scheme = ColorScheme.fromSeed(
    seedColor: Color(style.seed),
    brightness: brightness,
  ).copyWith(
    primary: accent,
    secondary: accent,
    surface: surface,
    surfaceContainerLowest: background,
    surfaceContainerLow: Color.lerp(background, surface, 0.55)!,
    surfaceContainer: Color.lerp(background, surface, 0.72)!,
    surfaceContainerHigh: Color.lerp(background, surface, 0.84)!,
    surfaceContainerHighest: Color.lerp(background, surface, 0.93)!,
    outline: dark ? Colors.white24 : Colors.black12,
    outlineVariant: dark ? Colors.white12 : Colors.black12,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    dividerColor: dark ? Colors.white12 : const Color(0x16000000),
    visualDensity: VisualDensity(
      horizontal: style.density.toDouble(),
      vertical: style.density.toDouble(),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: themeId == 'ios',
      toolbarHeight: desktop ? 54 : 56,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      isDense: themeId == 'fluent' || themeId == 'retro',
      contentPadding: EdgeInsets.symmetric(
        horizontal: themeId == 'oneui' ? 18 : 14,
        vertical: themeId == 'fluent' ? 10 : 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(
          color: themeId == 'retro'
              ? (dark ? Colors.white30 : const Color(0xFF7895B1))
              : Colors.transparent,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: accent, width: 1.6),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? Colors.white : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? accent : null,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: dark ? Colors.white12 : const Color(0x19000000),
      thickness: themeId == 'retro' ? 1.2 : 0.7,
      space: themeId == 'oneui' ? 1 : 0.7,
    ),
  );
}

class _StrasseThemeStyle {
  final int seed;
  final int lightBackground;
  final int darkBackground;
  final int lightSurface;
  final int darkSurface;
  final int lightAccent;
  final int darkAccent;
  final int radius;
  final int density;

  const _StrasseThemeStyle({
    required this.seed,
    required this.lightBackground,
    required this.darkBackground,
    required this.lightSurface,
    required this.darkSurface,
    required this.lightAccent,
    required this.darkAccent,
    required this.radius,
    required this.density,
  });
}
