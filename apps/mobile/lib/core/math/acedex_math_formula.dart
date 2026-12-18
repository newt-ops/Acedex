import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'latex_normalizer.dart';

/// Renders a standalone formula / mathematical equation (e.g. unit formula cards)
/// using genuine TeX typesetting with horizontal scroll protection and a
/// zero-crash readable Unicode math fallback.
class AcedexMathFormula extends StatelessWidget {
  final String expr;
  final double fontSize;
  final Color? color;
  final FontWeight fontWeight;
  final bool displayStyle;
  final Alignment alignment;

  const AcedexMathFormula({
    super.key,
    required this.expr,
    this.fontSize = 15,
    this.color,
    this.fontWeight = FontWeight.w600,
    this.displayStyle = false,
    this.alignment = Alignment.centerLeft,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.onSurface;
    final readable = LatexNormalizer.toReadableFallback(expr);
    final tex = LatexNormalizer.toTex(expr, isStandaloneFormula: true);

    final effectiveStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: effectiveColor,
      height: 1.25,
    );

    return Semantics(
      label: readable,
      child: Align(
        alignment: alignment,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Math.tex(
            tex,
            mathStyle: displayStyle ? MathStyle.display : MathStyle.text,
            textStyle: effectiveStyle,
            onErrorFallback: (_) => Text(
              readable,
              style: effectiveStyle,
            ),
          ),
        ),
      ),
    );
  }
}
