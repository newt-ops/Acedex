import 'package:flutter/material.dart';

/// Canonical Acedex Leaf-'A' Brand Mark Widget
///
/// Renders the crisp 1024px transparent Leaf-'A' logo mark from
/// `assets/images/acedex_logo_mark.png`, tinted cleanly to [color].
class AcedexLogo extends StatelessWidget {
  final double size;
  final Color? color;

  const AcedexLogo({super.key, this.size = 48.0, this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedColor =
        color ?? (isDark ? Colors.white : const Color(0xFF036D3D));

    return Image.asset(
      'assets/images/acedex_logo_mark.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: resolvedColor,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) =>
          Icon(Icons.eco_rounded, size: size * 0.85, color: resolvedColor),
    );
  }
}
