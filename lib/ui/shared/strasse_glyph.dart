import 'package:flutter/material.dart';

class StrasseGlyph extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final double size;
  final double tileSize;

  const StrasseGlyph({
    super.key,
    required this.icon,
    this.tint = const Color(0xFF3B8FD8),
    this.size = 21,
    this.tileSize = 42,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(tileSize * 0.32);
    final topColor = Color.lerp(tint, Colors.white, 0.22)!;
    final bottomColor = Color.lerp(tint, Colors.black, 0.16)!;

    return Container(
      width: tileSize,
      height: tileSize,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, tint, bottomColor],
          stops: const [0, 0.52, 1],
        ),
        border: Border.all(
          color: Colors.white.withOpacity(0.30),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: tint.withOpacity(0.20),
            blurRadius: tileSize * 0.24,
            spreadRadius: -tileSize * 0.08,
            offset: Offset(0, tileSize * 0.09),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: tileSize * 0.08,
            offset: Offset(0, tileSize * 0.025),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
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
                color: Colors.white,
                shadows: [
                  Shadow(
                    color: Colors.black.withOpacity(0.13),
                    blurRadius: tileSize * 0.07,
                    offset: Offset(0, tileSize * 0.025),
                  ),
                ],
              ),
            ),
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
