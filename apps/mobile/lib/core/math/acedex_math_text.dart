import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'latex_normalizer.dart';
import 'math_content_tokenizer.dart';

/// Drop-in text widget that seamlessly mixes prose with inline (`$...$`, `\(...\)`)
/// and display (`$$...$$`, `\[...\]`) LaTeX equations, plus unwrapped TeX commands.
class AcedexMathText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final Color? mathColor;
  final double? mathFontSize;
  final bool highlightLeadingColonTerm;
  final bool boldLeadingPhrase;
  final bool lineThrough;

  const AcedexMathText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow,
    this.mathColor,
    this.mathFontSize,
    this.highlightLeadingColonTerm = false,
    this.boldLeadingPhrase = false,
    this.lineThrough = false,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = (style ?? DefaultTextStyle.of(context).style).copyWith(
      color: style?.color ?? Theme.of(context).colorScheme.onSurface,
      decoration: lineThrough ? TextDecoration.lineThrough : style?.decoration,
    );
    final effectiveMathColor = mathColor ?? baseStyle.color;
    final effectiveMathFontSize =
        mathFontSize ?? ((baseStyle.fontSize ?? 14.0) * 1.04);

    final segments = MathContentTokenizer.tokenize(text);
    final readableLabel = LatexNormalizer.toReadableFallback(text);

    // Fast path: plain prose with no math segments
    if (segments.isEmpty || segments.every((s) => !s.isMath)) {
      final plainText = segments.isEmpty
          ? text
          : segments.map((s) => s.content).join();
      if (highlightLeadingColonTerm || boldLeadingPhrase) {
        return Semantics(
          label: readableLabel,
          child: Text.rich(
            _buildHighlightedPlainSpan(plainText, baseStyle),
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow ?? TextOverflow.clip,
          ),
        );
      }
      return Text(
        plainText,
        style: baseStyle,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    // Group adjacent inline spans together, breaking into horizontally scrollable
    // rows whenever blockMath (`$$...$$` / `\[...\]`) appears.
    final hasBlock = segments.any((s) => s.type == MathSegmentType.blockMath);
    if (!hasBlock) {
      return Semantics(
        label: readableLabel,
        child: Text.rich(
          _buildInlineTextSpan(
            segments,
            baseStyle: baseStyle,
            mathColor: effectiveMathColor!,
            mathFontSize: effectiveMathFontSize,
            highlightLeading: highlightLeadingColonTerm || boldLeadingPhrase,
          ),
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow ?? TextOverflow.clip,
        ),
      );
    }

    final columnChildren = <Widget>[];
    final currentInlineGroup = <MathSegment>[];
    bool isFirstLine = true;

    void flushInlineGroup() {
      if (currentInlineGroup.isEmpty) return;
      final hasVisibleText = currentInlineGroup.any(
        (s) => s.isMath || s.content.trim().isNotEmpty,
      );
      if (hasVisibleText) {
        columnChildren.add(
          Text.rich(
            _buildInlineTextSpan(
              List<MathSegment>.from(currentInlineGroup),
              baseStyle: baseStyle,
              mathColor: effectiveMathColor!,
              mathFontSize: effectiveMathFontSize,
              highlightLeading: highlightLeadingColonTerm && isFirstLine,
            ),
            textAlign: textAlign,
          ),
        );
        isFirstLine = false;
      }
      currentInlineGroup.clear();
    }

    for (final seg in segments) {
      if (seg.type == MathSegmentType.blockMath) {
        flushInlineGroup();
        isFirstLine = false;
        final blockTex = LatexNormalizer.toTex(seg.content, isStandaloneFormula: true);
        columnChildren.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Math.tex(
                blockTex,
                mathStyle: MathStyle.display,
                textStyle: baseStyle.copyWith(
                  fontSize: effectiveMathFontSize * 1.08,
                  color: effectiveMathColor,
                ),
                onErrorFallback: (_) => Text(
                  LatexNormalizer.toReadableFallback(seg.content),
                  style: baseStyle,
                ),
              ),
            ),
          ),
        );
      } else {
        currentInlineGroup.add(seg);
      }
    }
    flushInlineGroup();

    return Semantics(
      label: readableLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: columnChildren,
      ),
    );
  }

  TextSpan _buildInlineTextSpan(
    List<MathSegment> segments, {
    required TextStyle baseStyle,
    required Color mathColor,
    required double mathFontSize,
    required bool highlightLeading,
  }) {
    final children = <InlineSpan>[];
    bool boldPrefixApplied = false;

    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      if (!seg.isMath) {
        if (highlightLeading && !boldPrefixApplied && i == 0) {
          final highlighted = _trySplitLeadingTerm(seg.content, baseStyle);
          if (highlighted != null) {
            children.addAll(highlighted);
            boldPrefixApplied = true;
            continue;
          }
        }
        children.add(TextSpan(text: seg.content, style: baseStyle));
      } else {
        final tex = LatexNormalizer.toTex(seg.content, isStandaloneFormula: false);
        Widget mathWidget = Math.tex(
          tex,
          mathStyle: MathStyle.text,
          textStyle: baseStyle.copyWith(
            fontSize: mathFontSize,
            color: mathColor,
            decoration: TextDecoration.none,
          ),
          onErrorFallback: (_) => Text(
            LatexNormalizer.toReadableFallback(seg.content),
            style: baseStyle,
          ),
        );

        if (lineThrough) {
          mathWidget = _StrikeThroughOverlay(
            color: baseStyle.decorationColor ?? mathColor,
            thickness: baseStyle.decorationThickness ?? 1.5,
            child: mathWidget,
          );
        }

        children.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: mathWidget,
            ),
          ),
        );
      }
    }

    return TextSpan(style: baseStyle, children: children);
  }

  TextSpan _buildHighlightedPlainSpan(String text, TextStyle baseStyle) {
    final parts = _trySplitLeadingTerm(text, baseStyle);
    if (parts == null) return TextSpan(text: text, style: baseStyle);
    return TextSpan(style: baseStyle, children: parts);
  }

  List<InlineSpan>? _trySplitLeadingTerm(String text, TextStyle baseStyle) {
    final colonMatch = RegExp(r'^([^:]{2,42}):\s*(.*)$').firstMatch(text);
    if (colonMatch != null) {
      return [
        TextSpan(
          text: '${colonMatch.group(1)}: ',
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ),
        TextSpan(
          text: colonMatch.group(2),
          style: baseStyle.copyWith(fontWeight: FontWeight.w400),
        ),
      ];
    }

    final dashMatch = RegExp(r'^([^—]{2,42})\s+—\s+(.*)$').firstMatch(text);
    if (dashMatch != null) {
      return [
        TextSpan(
          text: '${dashMatch.group(1)} — ',
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ),
        TextSpan(
          text: dashMatch.group(2),
          style: baseStyle.copyWith(fontWeight: FontWeight.w400),
        ),
      ];
    }

    if (boldLeadingPhrase && text.trim().isNotEmpty) {
      final connectorMatch = RegExp(
        r'^([A-Za-z0-9][A-Za-z0-9\s,&/-]{2,34}?)\s+(?=(?:using|with|from|between|across|along|in|for|via|\()\b)(.*)$',
        caseSensitive: false,
      ).firstMatch(text);
      if (connectorMatch != null) {
        return [
          TextSpan(
            text: connectorMatch.group(1)!,
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text: ' ${connectorMatch.group(2)}',
            style: baseStyle.copyWith(fontWeight: FontWeight.w400),
          ),
        ];
      }

      final parenMatch = RegExp(r'^([^(]{3,34})(\(.*$)').firstMatch(text);
      if (parenMatch != null) {
        return [
          TextSpan(
            text: parenMatch.group(1)!,
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text: parenMatch.group(2)!,
            style: baseStyle.copyWith(fontWeight: FontWeight.w400),
          ),
        ];
      }

      final words = text.split(RegExp(r'\s+'));
      if (words.length >= 4) {
        final head = words.take(3).join(' ');
        final tail = text.substring(head.length);
        return [
          TextSpan(
            text: head,
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text: tail,
            style: baseStyle.copyWith(fontWeight: FontWeight.w400),
          ),
        ];
      }
    }

    return null;
  }
}

class _StrikeThroughOverlay extends StatelessWidget {
  final Widget child;
  final Color color;
  final double thickness;

  const _StrikeThroughOverlay({
    required this.child,
    required this.color,
    required this.thickness,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        child,
        Positioned.fill(
          child: Center(
            child: Container(
              height: thickness,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
