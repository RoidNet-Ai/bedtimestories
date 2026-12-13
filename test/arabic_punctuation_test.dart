// Two classes of Arabic punctuation error that make an app look machine-made:
// a sentence that ends on a comma instead of a full stop, and the Arabic
// decimal separator (٫) dropped between clauses where a comma (،) belongs.
// This sweep covers the whole string table and every line of story content.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

/// A comma, Arabic or Latin, sitting at the end of a line or of the string.
final _trailingComma = RegExp(r'[,،][ \t]*$', multiLine: true);

/// A digit, Arabic-Indic or Latin.
final _digit = RegExp(r'[0-9٠-٩]');

/// True when every ٫ in [text] sits between two digits, which is the only
/// place a decimal separator belongs.
bool _decimalIsOnlyBetweenDigits(String text) {
  for (var i = 0; i < text.length; i++) {
    if (text[i] != '٫') continue;
    final before = i > 0 ? text[i - 1] : '';
    final after = i + 1 < text.length ? text[i + 1] : '';
    if (!_digit.hasMatch(before) || !_digit.hasMatch(after)) return false;
  }
  return true;
}

/// Every user-facing string in the app: both string tables and every text
/// field of the story bank, keyed by where it lives.
Map<String, String> _allText() {
  final out = <String, String>{};
  for (final entry in Strings.arabicTable.entries) {
    out['ar.${entry.key}'] = entry.value;
  }
  final bank =
      jsonDecode(File('assets/stories/stories.json').readAsStringSync())
          as Map<String, dynamic>;
  void walk(Object? value, String path) {
    if (value is String) {
      out[path] = value;
    } else if (value is List) {
      for (var i = 0; i < value.length; i++) {
        walk(value[i], '$path[$i]');
      }
    } else if (value is Map) {
      value.forEach((k, v) => walk(v, '$path.$k'));
    }
  }

  walk(bank, 'stories');
  return out;
}

void main() {
  final text = _allText();

  test('the sweep really sees the whole app', () {
    expect(text.length, greaterThan(600),
        reason: 'the punctuation sweep only found ${text.length} strings');
    expect(text.keys.where((k) => k.startsWith('ar.')).length, greaterThan(80),
        reason: 'the Arabic string table is not in the sweep');
  });

  test('no string ends a sentence on a comma', () {
    expect(text, isNotEmpty, reason: 'the text under test must not be empty, or this passes over nothing');
    final offenders = <String>[];
    text.forEach((key, value) {
      for (final m in _trailingComma.allMatches(value)) {
        offenders.add('$key -> ...${value.substring(m.start > 40 ? m.start - 40 : 0, m.end).trim()}');
      }
    });
    expect(offenders, isEmpty,
        reason: 'a sentence ends on a comma:\n${offenders.join('\n')}');
  });

  test('the Arabic decimal separator only ever sits between digits', () {
    expect(text, isNotEmpty, reason: 'the text under test must not be empty, or this passes over nothing');
    final offenders = text.entries
        .where((e) => e.value.contains('٫') && !_decimalIsOnlyBetweenDigits(e.value))
        .map((e) => '${e.key} -> ${e.value}')
        .toList();
    expect(offenders, isEmpty,
        reason: '٫ used as punctuation:\n${offenders.join('\n')}');
  });
}
