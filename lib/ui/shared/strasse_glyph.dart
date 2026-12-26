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
    final profileId = tokens?.profile.id ?? 'strasse';
    final palette = tokens?.palette;
    final accent = tint ?? palette?.accent ?? theme.colorScheme.primary;
    final geometry = tokens?.profile.geometry;
    final scale = tileSize / 42;
    final radiusValue = ((tokens?.viewport.actionButtonRadius ?? geometry?.radiusMedium ?? 13) * scale)
        .clamp(3.0, tileSize * 0.46)
        .toDouble();
    final radius = BorderRadius.circular(radiusValue);

    final Color background = switch (profileId) {
      'ios' => palette?.surface ?? theme.colorScheme.surface,
      'material' => Color.lerp(
          palette?.accent ?? theme.colorScheme.primary,
          palette?.surface ?? theme.colorScheme.surface,
          0.86,
        )!,
      'fluent' => palette?.surfaceRaised ?? theme.colorScheme.surface,
      'retro' => palette?.surfaceSunken ?? theme.colorScheme.surfaceContainerLow,
      _ => accent,
    };
    final iconColor = switch (profileId) {
      'oneui' || 'strasse' => Colors.white,
      _ => accent,
    };
    final gradient = switch (profileId) {
      'oneui' => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.white, 0.18)!,
            accent,
            Color.lerp(accent, Colors.black, 0.13)!,
          ],
          stops: const [0, 0.55, 1],
        ),
      'retro' => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(background, Colors.white, 0.45)!,
            background,
            Color.lerp(background, Colors.black, 0.12)!,
          ],
        ),
      'strasse' => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.white, 0.14)!,
            accent,
            Color.lerp(accent, Colors.black, 0.16)!,
          ],
        ),
      _ => null,
    };
    final borderColor = switch (profileId) {
      'retro' => palette?.border ?? theme.colorScheme.outline,
      'ios' => palette?.divider ?? theme.colorScheme.outlineVariant,
      _ => Colors.white.withOpacity(profileId == 'oneui' ? 0.28 : 0.12),
    };
    final shadowOpacity = switch (profileId) {
      'oneui' => 0.16,
      'strasse' => 0.14,
      'retro' => 0.2,
      _ => 0.045,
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
              blurRadius: tileSize * (profileId == 'retro' ? 0.16 : 0.22),
              offset: Offset(0, tileSize * 0.055),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (profileId == 'oneui' || profileId == 'strasse')
              Positioned(
                top: -tileSize * 0.34,
                left: -tileSize * 0.16,
                child: Container(
                  width: tileSize * 0.88,
                  height: tileSize * 0.72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.13),
                  ),
                ),
              ),
            Center(
              child: Icon(
                icon,
                size: size,
                color: iconColor,
                shadows: profileId == 'oneui' || profileId == 'strasse'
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
            if (profileId == 'retro')
              Positioned(
                left: tileSize * 0.12,
                right: tileSize * 0.12,
                top: tileSize * 0.10,
                child: Container(
                  height: 1,
                  color: Colors.white.withOpacity(0.62),
                ),
              ),
            if (profileId == 'strasse')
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
