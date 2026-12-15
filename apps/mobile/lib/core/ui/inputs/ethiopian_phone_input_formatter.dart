import 'package:flutter/services.dart';

/// Live Ethiopian Phone Spacing Formatter (`912 345 678` / `0912 345 678`)
///
/// Supports national entries starting with `9`, `7` (`XXX XXX XXX`, max 9 digits)
/// as well as leading-zero entries starting with `09`, `07` (`XXXX XXX XXX`,
/// max 10 digits), and strips pasted `+251` / `251` country codes automatically
/// while preserving cursor position during typing and deletions.
class EthiopianPhoneInputFormatter extends TextInputFormatter {
  /// Extracts national digits (stripping leading `251` / `+251` if present)
  /// and inserts readable grouping spaces without altering semantic digits.
  static String format(String input) {
    final digits = _extractNationalDigits(input);
    if (digits.isEmpty) return '';

    final hasLeadingZero = digits.startsWith('0');
    final firstBreak = hasLeadingZero ? 4 : 3;
    final secondBreak = hasLeadingZero ? 7 : 6;
    final maxDigits = hasLeadingZero ? 10 : 9;
    final clamped = digits.length > maxDigits
        ? digits.substring(0, maxDigits)
        : digits;

    final buffer = StringBuffer();
    for (var i = 0; i < clamped.length; i++) {
      if (i == firstBreak || i == secondBreak) {
        buffer.write(' ');
      }
      buffer.write(clamped[i]);
    }
    return buffer.toString();
  }

  /// Formats any stored Ethiopian phone number (`+2519...`, `09...`, `9...`)
  /// into spaced international notation (`+251 9XX XXX XXX`).
  static String formatInternational(String input) {
    var digits = _extractNationalDigits(input);
    if (digits.startsWith('0') && digits.length > 1) {
      digits = digits.substring(1);
    }
    final formatted = format(digits);
    if (formatted.isEmpty) return input.trim();
    return '+251 $formatted';
  }

  static String _extractNationalDigits(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('251') && digits.length > 3) {
      digits = digits.substring(3);
    }
    return digits;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) return newValue;

    final formatted = format(raw);

    // Count how many digits precede the incoming selection cursor.
    final rawCursor = newValue.selection.extentOffset.clamp(0, raw.length);
    final rawDigitsBeforeCursor = raw
        .substring(0, rawCursor)
        .replaceAll(RegExp(r'\D'), '')
        .length;

    // Account for stripped `251` country code prefix if pasted.
    final rawDigitTotal = raw.replaceAll(RegExp(r'\D'), '').length;
    final formattedDigitTotal = formatted.replaceAll(' ', '').length;
    final strippedLeading =
        raw.replaceAll(RegExp(r'\D'), '').startsWith('251') && rawDigitTotal > 3
        ? 3
        : 0;
    final targetDigitIndex = (rawDigitsBeforeCursor - strippedLeading).clamp(
      0,
      formattedDigitTotal,
    );

    var cursorOffset = 0;
    var seenDigits = 0;
    while (cursorOffset < formatted.length && seenDigits < targetDigitIndex) {
      if (formatted[cursorOffset] != ' ') {
        seenDigits++;
      }
      cursorOffset++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }
}
