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
    final radius = BorderRadius.circular(tileSize * 0.34);
    return Container(
      width: tileSize,
      height: tileSize,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(tint, Colors.white, 0.13)!,
            Color.lerp(tint, Colors.black, 0.12)!,
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.24), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: tint.withOpacity(0.18),
            blurRadius: tileSize * 0.22,
            offset: Offset(0, tileSize * 0.07),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size, color: Colors.white),
    );
  }
}
