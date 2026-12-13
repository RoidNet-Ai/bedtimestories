// Arabic UI shows Arabic-Indic digits. This guard fails if a Latin digit ever
// reaches a string a parent can read, in the string table or in the stories.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/l10n/digits.dart';
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

final _latinDigit = RegExp(r'[0-9]');

void main() {
  test('the converter maps digits and the decimal separator', () {
    expect(arabicDigits('1 من 8'), '١ من ٨');
    expect(arabicDigits('01:12'), '٠١:١٢');
    expect(arabicDigits('42%'), '٤٢%');
    expect(arabicDigits('4.5'), '٤٫٥');
    expect(arabicDigits('١ من ٨'), '١ من ٨');
  });

  test('no Arabic string in the table renders a Latin digit', () {
    final strings = Strings('ar');
    final offenders = <String>[];
    expect(Strings.arabicTable.keys, isNotEmpty, reason: 'the subject of this test must not be empty, or it passes over nothing');
    for (final key in Strings.arabicTable.keys) {
      final rendered = strings.t(key, {'i': '1', 'n': '8', 'v': '01:12'});
      if (_latinDigit.hasMatch(rendered)) offenders.add('$key = $rendered');
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('no Arabic story text carries a Latin digit', () {
    final bank =
        jsonDecode(File('assets/stories/stories.json').readAsStringSync())
            as Map<String, dynamic>;
    final offenders = <String>[];
    expect(bank['stories'] as List, isNotEmpty, reason: 'the subject of this test must not be empty, or it passes over nothing');
    for (final raw in bank['stories'] as List) {
      final s = raw as Map<String, dynamic>;
      final fields = <String>[
        s['titleAr'] as String,
        s['moralAr'] as String? ?? '',
        ...(s['pages'] as List).cast<String>(),
        ...(s['promptsAr'] as List).cast<String>(),
      ];
      for (final field in fields) {
        if (_latinDigit.hasMatch(field)) offenders.add('${s['id']}: $field');
      }
    }
    expect(offenders, isEmpty, reason: offenders.take(5).join('\n'));
  });
}
