import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:strasse_design_system/strasse_design_system.dart';

void main() {
  group('StrasseDesignSystem profiles', () {
    test('exposes six app-agnostic profiles', () {
      expect(
        StrasseDesignSystem.profiles.keys.toSet(),
        {'strasse', 'oneui', 'ios', 'material', 'fluent', 'retro'},
      );
    });

    test('uses the same One UI profile with separate mobile and desktop ergonomics', () {
      final profile = StrasseDesignSystem.profile('oneui');
      expect(profile.mobile.navigationPlacement, NavigationPlacement.bottom);
      expect(profile.mobile.iconTreatment, IconTreatment.softRounded);
      expect(profile.mobile.usesLargeSectionTitles, isTrue);
      expect(profile.mobile.controlHeight, greaterThan(profile.desktop.controlHeight));
      expect(profile.desktop.collectionPresentation, CollectionPresentation.horizontalStrip);
    });

    test('keeps platform conventions in viewport tokens, not app-specific code', () {
      final safari = StrasseDesignSystem.profile('ios');
      final fluent = StrasseDesignSystem.profile('fluent');
      final retro = StrasseDesignSystem.profile('retro');

      expect(safari.mobile.surfaceTreatment, SurfaceTreatment.solid);
      expect(safari.mobile.blurSigma, 0);
      expect(safari.mobile.usesFloatingControls, isFalse);
      expect(safari.mobile.iconTreatment, IconTreatment.outline);
      expect(safari.desktop.navigationPlacement, NavigationPlacement.integrated);
      expect(fluent.desktop.navigationPlacement, NavigationPlacement.side);
      expect(fluent.desktop.surfaceTreatment, SurfaceTreatment.acrylic);
      expect(fluent.desktop.iconTreatment, IconTreatment.fluent);
      expect(retro.mobile.surfaceTreatment, SurfaceTreatment.skeuomorphic);
      expect(retro.mobile.fontFamily, 'Helvetica Neue');
      expect(retro.desktop.fontFamily, 'Segoe UI');
      expect(retro.desktop.iconTreatment, IconTreatment.skeuomorphic);
      expect(retro.desktop.menuPresentation, MenuPresentation.classicMenu);
      final chrome = StrasseDesignSystem.profile('material');
      expect(chrome.mobile.searchFieldRadius, 999);
      expect(chrome.mobile.menuPresentation, MenuPresentation.popover);
      expect(chrome.desktop.searchFieldRadius, 999);
      expect(
        StrasseDesignSystem.profile('fluent').desktop.menuPresentation,
        MenuPresentation.commandSurface,
      );
    });

    test('creates a ThemeData with a semantic token extension', () {
      final theme = StrasseDesignSystem.themeData(
        profileId: 'material',
        brightness: Brightness.light,
        target: DesignTarget.mobile,
      );
      final tokens = theme.extension<StrasseDesignTheme>();

      expect(tokens, isNotNull);
      expect(tokens!.profile.id, 'material');
      expect(tokens.target, DesignTarget.mobile);
      expect(tokens.viewport.controlHeight, 48);
      expect(theme.colorScheme.primary, tokens.palette.accent);
      expect(tokens.viewport.searchFieldRadius, 999);
      expect(tokens.viewport.fontFamily, 'Roboto');
      expect(tokens.viewport.iconTreatment, IconTreatment.duotone);
      expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
      expect(
        theme.bottomSheetTheme.showDragHandle,
        isTrue,
      );
    });

    test('keeps Safari classic by default and enables Liquid Glass only on request', () {
      final classic = StrasseDesignSystem.themeData(
        profileId: 'ios',
        brightness: Brightness.light,
        target: DesignTarget.mobile,
      ).extension<StrasseDesignTheme>()!;
      final glass = StrasseDesignSystem.themeData(
        profileId: 'ios',
        brightness: Brightness.light,
        target: DesignTarget.mobile,
        safariLiquidGlass: true,
      ).extension<StrasseDesignTheme>()!;

      expect(classic.viewport.surfaceTreatment, SurfaceTreatment.solid);
      expect(classic.viewport.blurSigma, 0);
      expect(classic.viewport.usesFloatingControls, isFalse);
      expect(glass.viewport.surfaceTreatment, SurfaceTreatment.liquid);
      expect(glass.viewport.blurSigma, 24);
      expect(glass.viewport.overlayOpacity, 0.82);
      expect(glass.viewport.usesFloatingControls, isTrue);
      expect(glass.profile.id, 'ios');
    });

    test('keeps macOS Safari classic and Liquid Glass independent from iPhone Safari', () {
      final classicDesktop = StrasseDesignSystem.themeData(
        profileId: 'ios',
        brightness: Brightness.light,
        target: DesignTarget.desktop,
      ).extension<StrasseDesignTheme>()!;
      final glassDesktop = StrasseDesignSystem.themeData(
        profileId: 'ios',
        brightness: Brightness.light,
        target: DesignTarget.desktop,
        safariDesktopLiquidGlass: true,
      ).extension<StrasseDesignTheme>()!;
      final mobileGlassOnly = StrasseDesignSystem.themeData(
        profileId: 'ios',
        brightness: Brightness.light,
        target: DesignTarget.desktop,
        safariLiquidGlass: true,
      ).extension<StrasseDesignTheme>()!;
      final mobileClassicOnly = StrasseDesignSystem.themeData(
        profileId: 'ios',
        brightness: Brightness.light,
        target: DesignTarget.mobile,
        safariDesktopLiquidGlass: true,
      ).extension<StrasseDesignTheme>()!;

      expect(classicDesktop.viewport.surfaceTreatment, SurfaceTreatment.solid);
      expect(classicDesktop.viewport.blurSigma, 0);
      expect(classicDesktop.viewport.usesFloatingControls, isFalse);
      expect(glassDesktop.viewport.surfaceTreatment, SurfaceTreatment.liquid);
      expect(glassDesktop.viewport.blurSigma, 28);
      expect(glassDesktop.viewport.overlayOpacity, 0.72);
      expect(glassDesktop.viewport.usesFloatingControls, isTrue);
      expect(mobileGlassOnly.viewport.surfaceTreatment, SurfaceTreatment.solid);
      expect(mobileClassicOnly.viewport.surfaceTreatment, SurfaceTreatment.solid);
    });

    test('falls back to Strasse for an unknown profile ID', () {
      expect(StrasseDesignSystem.profile('missing').id, 'strasse');
      expect(StrasseDesignSystem.profile('safari').id, 'ios');
      expect(StrasseDesignSystem.profile('chrome').id, 'material');
      expect(StrasseDesignSystem.profile('edge').id, 'fluent');
    });

    test('supports AMOLED dark mode without losing profile identity', () {
      final theme = StrasseDesignSystem.themeData(
        profileId: 'oneui',
        brightness: Brightness.dark,
        target: DesignTarget.mobile,
        amoled: true,
      );
      final tokens = theme.extension<StrasseDesignTheme>()!;

      expect(theme.scaffoldBackgroundColor, Colors.black);
      expect(tokens.profile.id, 'oneui');
      expect(tokens.palette.canvas, Colors.black);
    });
  });

  testWidgets('generic primitives read the active profile tokens', (tester) async {
    final theme = StrasseDesignSystem.themeData(
      profileId: 'fluent',
      brightness: Brightness.light,
      target: DesignTarget.desktop,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                StrasseSurface(
                  level: StrasseSurfaceLevel.raised,
                  child: const Text('Reusable panel'),
                ),
                const SizedBox(height: 12),
                const StrasseSearchField(hintText: 'Search all apps'),
                const StrasseSectionHeading(
                  title: 'General',
                  subtitle: 'A shared section header',
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Reusable panel'), findsOneWidget);
    expect(find.text('General'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });
}
