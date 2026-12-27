import 'package:flutter/material.dart';
import 'package:strasse_design_system/strasse_design_system.dart';
import 'profile_icons.dart';

class StrasseGlyph extends StatelessWidget {
  final IconData icon;
  final String? semanticId;
  final Color? tint;
  final double size;
  final double tileSize;

  const StrasseGlyph({super.key, required this.icon, this.semanticId, this.tint, this.size = 21, this.tileSize = 42});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<StrasseDesignTheme>();
    final profileId = tokens?.profile.id ?? 'strasse';
    final palette = tokens?.palette;
    final geometry = tokens?.profile.geometry;
    final treatment = tokens?.viewport.iconTreatment ?? IconTreatment.outline;
    final accent = tint ?? palette?.accent ?? theme.colorScheme.primary;
    final surface = palette?.surface ?? theme.colorScheme.surface;
    final displayIcon = semanticId == null ? icon : BrowserProfileIcons.category(profileId, semanticId!, fallback: icon);
    final scale = tileSize / 42;
    final radiusValue = ((tokens?.viewport.actionButtonRadius ?? geometry?.radiusMedium ?? 11) * scale).clamp(3.0, tileSize * 0.46).toDouble();

    if (profileId == 'strasse') {
      return Container(
        width: tileSize,
        height: tileSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Color.lerp(surface, accent, 0.075),
          borderRadius: BorderRadius.circular((tileSize * 0.24).clamp(7.0, 12.0)),
          border: Border.all(color: palette?.border ?? theme.colorScheme.outlineVariant, width: 0.7),
        ),
        child: Icon(displayIcon, size: size, color: accent),
      );
    }
    if (profileId == 'ios') {
      return SizedBox(width: tileSize, height: tileSize, child: Center(child: Icon(displayIcon, size: size, color: accent)));
    }
    if (treatment == IconTreatment.fluent) {
      return Container(
        width: tileSize,
        height: tileSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(radiusValue.clamp(4.0, 9.0)),
          border: Border.all(color: palette?.divider ?? theme.colorScheme.outlineVariant, width: 0.8),
        ),
        child: Icon(displayIcon, size: size, color: accent),
      );
    }
    if (treatment == IconTreatment.skeuomorphic) {
      return Container(
        width: tileSize,
        height: tileSize,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(surface, Colors.white, 0.48)!, surface, Color.lerp(surface, Colors.black, 0.09)!],
          ),
          borderRadius: BorderRadius.circular(radiusValue.clamp(2.0, 7.0)),
          border: Border.all(color: palette?.border ?? theme.colorScheme.outline, width: 1),
          boxShadow: const [
            BoxShadow(color: Color(0x33FFFFFF), offset: Offset(0, 1)),
            BoxShadow(color: Color(0x26000000), blurRadius: 2, offset: Offset(0, 2)),
          ],
        ),
        child: Center(child: Icon(displayIcon, size: size, color: palette?.accent ?? accent)),
      );
    }
    final background = treatment == IconTreatment.duotone ? Color.lerp(accent, surface, 0.86)! : Color.lerp(accent, surface, 0.89)!;
    final radius = BorderRadius.circular(treatment == IconTreatment.softRounded ? radiusValue.clamp(13.0, 21.0) : radiusValue.clamp(8.0, 15.0));
    return Container(
      width: tileSize,
      height: tileSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, borderRadius: radius,
        border: Border.all(color: palette?.border ?? theme.colorScheme.outlineVariant, width: 0.6)),
      child: Icon(displayIcon, size: size, color: accent),
    );
  }
}
