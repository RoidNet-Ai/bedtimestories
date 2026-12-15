// Latin digits (0-9) everywhere a user reads a number, in every language
// (owner rule 2026-12-15): Arabic UI, counters, ages, clocks and store
// prices. A localised store priceString can arrive in Arabic-Indic digits,
// so conversion is proven here and guarded in the rendered UI.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/l10n/digits.dart';
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

final _arabicIndic = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');

void main() {
  test('the converter maps Arabic-Indic digits and separators to Latin', () {
    expect(latinDigits('١ من ٨'), '1 من 8');
    expect(latinDigits('٠١:١٢'), '01:12');
    expect(latinDigits('٤٢٪'), '42%');
    expect(latinDigits('٤٫٥'), '4.5');
    // The exact store price from the owner's screenshot.
    expect(latinDigits('١٬٥٢٥٫٩٩ TRY'), '1,525.99 TRY');
    expect(latinDigits('۲٬۱۳۵٫۹۹ TRY'), '2,135.99 TRY');
    expect(latinDigits('1,525.99 TRY'), '1,525.99 TRY');
    expect(hasArabicIndicDigit('١٢٣'), isTrue);
    expect(hasArabicIndicDigit('123'), isFalse);
  });

  test('no Arabic string in the table renders an Arabic-Indic digit', () {
    final strings = Strings('ar');
    final offenders = <String>[];
    expect(Strings.arabicTable.keys, isNotEmpty,
        reason: 'the subject of this test must not be empty');
    for (final key in Strings.arabicTable.keys) {
      final rendered = strings.t(key, {'i': '١', 'n': '٨', 'm': '٧٠', 'v': '٠١:١٢', 'a': '٩', 'b': '٧'});
      if (_arabicIndic.hasMatch(rendered)) offenders.add('$key = $rendered');
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('story text renders in Latin digits through the converter', () {
    final bank =
        jsonDecode(File('assets/stories/stories.json').readAsStringSync())
            as Map<String, dynamic>;
    expect(bank['stories'] as List, isNotEmpty);
    for (final raw in bank['stories'] as List) {
      final s = raw as Map<String, dynamic>;
      final fields = <String>[
        s['titleAr'] as String,
        s['moralAr'] as String? ?? '',
        ...(s['pages'] as List).cast<String>(),
        ...(s['promptsAr'] as List).cast<String>(),
      ];
      for (final field in fields) {
        expect(_arabicIndic.hasMatch(latinDigits(field)), isFalse,
            reason: '${s['id']}: $field');
      }
    }
  });

  test('no locale NumberFormat can reintroduce Arabic-Indic digits', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final src = entity.readAsStringSync();
      if (src.contains('NumberFormat')) offenders.add(entity.path);
    }
    expect(offenders, isEmpty,
        reason: 'NumberFormat with an Arabic locale prints Arabic-Indic '
            'digits; use latinDigits instead: $offenders');
  });

  test('the no-English notice is gone from code and strings', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final src = entity.readAsStringSync();
      if (src.contains('no English version') ||
          src.contains('لا توجد نسخة إنجليزية') ||
          src.contains('contentLanguageNote')) {
        offenders.add(entity.path);
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
