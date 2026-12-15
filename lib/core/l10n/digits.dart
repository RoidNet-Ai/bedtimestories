/// Latin digits (0-9) for every numeral a user sees, in every language.
///
/// Owner rule (2026-12-15, all apps): Arabic UI, store prices and screenshots
/// use Latin digits, never Arabic-Indic (٠١٢٣٤٥٦٧٨٩). The store can still hand
/// back a localised [priceString] such as "١٬٥٢٥٫٩٩ TRY", so every displayed
/// string passes through [latinDigits] before it reaches the screen.
String latinDigits(String text) {
  if (text.isEmpty) return text;
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    if (rune >= 0x660 && rune <= 0x669) {
      // Arabic-Indic digits ٠-٩.
      buffer.writeCharCode(0x30 + rune - 0x660);
    } else if (rune >= 0x6F0 && rune <= 0x6F9) {
      // Extended Arabic-Indic digits ۰-۹.
      buffer.writeCharCode(0x30 + rune - 0x6F0);
    } else if (rune == 0x66B) {
      // Arabic decimal separator ٫.
      buffer.write('.');
    } else if (rune == 0x66C) {
      // Arabic thousands separator ٬.
      buffer.write(',');
    } else if (rune == 0x66A) {
      // Arabic percent sign ٪.
      buffer.write('%');
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// True when [text] still carries an Arabic-Indic digit. Guard tests use this
/// to prove nothing rendered can slip one past [latinDigits].
bool hasArabicIndicDigit(String text) => text.runes.any(
      (r) => (r >= 0x660 && r <= 0x669) || (r >= 0x6F0 && r <= 0x6F9),
    );
