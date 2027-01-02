import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

/// Unified icon renderer supporting both `IconData` (e.g. `SolarIconsBold.*`)
/// and `HugeIcons` stroke-rounded vector lists (`List<List<dynamic>>`).
class AcedexIcon extends StatelessWidget {
  final dynamic icon;
  final Color? color;
  final double size;

  const AcedexIcon({
    super.key,
    required this.icon,
    this.color,
    this.size = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? IconTheme.of(context).color;
    if (icon is List<List<dynamic>>) {
      return HugeIcon(
        icon: icon as List<List<dynamic>>,
        color: resolvedColor,
        size: size,
      );
    }
    if (icon is IconData) {
      return Icon(
        icon as IconData,
        color: resolvedColor,
        size: size,
      );
    }
    return SizedBox(width: size, height: size);
  }
}
