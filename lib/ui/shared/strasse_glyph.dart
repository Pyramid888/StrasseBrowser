import 'package:flutter/material.dart';
import 'package:strasse_design_system/strasse_design_system.dart';

class StrasseGlyph extends StatelessWidget {
  final IconData icon;
  final Color? tint;
  final double size;
  final double tileSize;

  const StrasseGlyph({
    super.key,
    required this.icon,
    this.tint,
    this.size = 21,
    this.tileSize = 42,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<StrasseDesignTheme>();
    final palette = tokens?.palette;
    final viewport = tokens?.viewport;
    final geometry = tokens?.profile.geometry;
    final treatment = viewport?.iconTreatment ?? IconTreatment.softRounded;
    final accent = tint ?? palette?.accent ?? theme.colorScheme.primary;
    final surface = palette?.surface ?? theme.colorScheme.surface;
    final scale = tileSize / 42;
    final radiusValue = ((viewport?.actionButtonRadius ??
                geometry?.radiusMedium ??
                13) *
            scale)
        .clamp(3.0, tileSize * 0.46)
        .toDouble();
    final radius = BorderRadius.circular(radiusValue);

    final background = switch (treatment) {
      IconTreatment.outline || IconTreatment.fluent => surface,
      IconTreatment.duotone => Color.lerp(
          accent,
          palette?.surface ?? surface,
          0.86,
        )!,
      IconTreatment.skeuomorphic =>
        palette?.surfaceSunken ?? theme.colorScheme.surfaceContainerLow,
      IconTreatment.roundedFilled || IconTreatment.softRounded => accent,
    };
    final iconColor = switch (treatment) {
      IconTreatment.outline || IconTreatment.fluent || IconTreatment.duotone =>
        accent,
      IconTreatment.roundedFilled ||
      IconTreatment.softRounded ||
      IconTreatment.skeuomorphic =>
        palette?.onAccent ?? Colors.white,
    };
    final gradient = switch (treatment) {
      IconTreatment.softRounded => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.white, 0.18)!,
            accent,
            Color.lerp(accent, Colors.black, 0.13)!,
          ],
          stops: const [0, 0.55, 1],
        ),
      IconTreatment.roundedFilled => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(accent, Colors.white, 0.12)!,
            accent,
            Color.lerp(accent, Colors.black, 0.11)!,
          ],
        ),
      IconTreatment.skeuomorphic => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(background, Colors.white, 0.45)!,
            background,
            Color.lerp(background, Colors.black, 0.12)!,
          ],
        ),
      IconTreatment.outline || IconTreatment.duotone || IconTreatment.fluent =>
        null,
    };
    final borderColor = switch (treatment) {
      IconTreatment.skeuomorphic =>
        palette?.border ?? theme.colorScheme.outline,
      IconTreatment.outline || IconTreatment.fluent =>
        palette?.divider ?? theme.colorScheme.outlineVariant,
      IconTreatment.duotone => accent.withOpacity(0.26),
      IconTreatment.roundedFilled || IconTreatment.softRounded =>
        Colors.white.withOpacity(0.30),
    };
    final shadowOpacity = switch (treatment) {
      IconTreatment.softRounded => 0.16,
      IconTreatment.skeuomorphic => 0.20,
      IconTreatment.roundedFilled => 0.10,
      IconTreatment.duotone || IconTreatment.outline || IconTreatment.fluent =>
        0.035,
    };

    return Container(
      width: tileSize,
      height: tileSize,
      decoration: BoxDecoration(
        color: background,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(
          color: borderColor,
          width: geometry?.borderHairline ?? 0.8,
        ),
        boxShadow: [
          if (shadowOpacity > 0)
            BoxShadow(
              color: Colors.black.withOpacity(
                theme.brightness == Brightness.dark
                    ? shadowOpacity * 0.9
                    : shadowOpacity,
              ),
              blurRadius: tileSize *
                  (treatment == IconTreatment.skeuomorphic ? 0.16 : 0.22),
              offset: Offset(0, tileSize * 0.055),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (treatment == IconTreatment.softRounded ||
                treatment == IconTreatment.roundedFilled)
              Positioned(
                top: -tileSize * 0.34,
                left: -tileSize * 0.16,
                child: Container(
                  width: tileSize * 0.88,
                  height: tileSize * 0.72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(
                      treatment == IconTreatment.softRounded ? 0.13 : 0.08,
                    ),
                  ),
                ),
              ),
            Center(
              child: Icon(
                icon,
                size: size,
                color: iconColor,
                shadows: treatment == IconTreatment.softRounded ||
                        treatment == IconTreatment.roundedFilled
                    ? [
                        Shadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: tileSize * 0.07,
                          offset: Offset(0, tileSize * 0.025),
                        ),
                      ]
                    : null,
              ),
            ),
            if (treatment == IconTreatment.skeuomorphic)
              Positioned(
                left: tileSize * 0.12,
                right: tileSize * 0.12,
                top: tileSize * 0.10,
                child: Container(
                  height: 1,
                  color: Colors.white.withOpacity(0.62),
                ),
              ),
            if (treatment == IconTreatment.softRounded)
              Positioned(
                left: tileSize * 0.18,
                right: tileSize * 0.18,
                bottom: tileSize * 0.075,
                child: Container(
                  height: 0.8,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
