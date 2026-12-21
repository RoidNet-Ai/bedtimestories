import 'dart:io';

import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

// The owner's decision on 2026-12-13 was one table, Arabic only, because an
// English shell around an Arabic story made no sense. On 2026-12-22 he
// reversed it: every story now carries its own English pages, titles and
// morals, so the shell follows the reader. The risk the one-table guard
// existed for is unchanged, so it is kept, aimed at the pair: a second table
// nobody keeps in sync.
void main() {
  final src = File('lib/core/l10n/strings.dart').readAsStringSync();
  Set<String> keysOf(String loc) {
    final start = src.indexOf("'$loc': {");
    if (start < 0) return <String>{};
    final end = src.indexOf('\n    },', start);
    final block = src.substring(start, end > 0 ? end : src.length);
    return RegExp(r"^      '([^']+)':", multiLine: true)
        .allMatches(block)
        .map((m) => m.group(1)!)
        .toSet();
  }

  test('every key Arabic has, English has too', () {
    final ar = keysOf('ar');
    final en = keysOf('en');
    expect(ar, isNotEmpty);
    expect(en, isNotEmpty);
    // Arabic counts a noun in six forms and English in two, so the forms
    // English does not use are the only keys it may be missing.
    final notEnglish = RegExp(r'_(zero|two|few|many)$');
    for (final k in ar) {
      if (notEnglish.hasMatch(k)) continue;
      expect(en.contains(k), isTrue, reason: 'missing in en: $k');
    }
    for (final k in en) {
      expect(ar.contains(k), isTrue, reason: 'en carries a key Arabic does not: $k');
    }
    expect(
      RegExp(r"supportedLocales: const \[Locale\('ar'\), Locale\('en'\)\]")
          .hasMatch(File('lib/app.dart').readAsStringSync()),
      isTrue,
      reason: 'a table nobody can reach is a table nobody keeps in sync',
    );
  });

  test('the English table reads English', () {
    // A row pasted across from the Arabic table is the defect this catches: an
    // Arabic sentence under an English shell is worse than a raw key, because
    // it looks finished.
    final arabic = RegExp(r'[\u0600-\u06FF\u0660-\u0669]');
    for (final e in Strings.englishTable.entries) {
      expect(e.value.trim(), isNotEmpty, reason: 'en/${e.key} is empty');
      expect(arabic.hasMatch(e.value), isFalse,
          reason: 'en/${e.key} reads ${e.value}');
    }
  });

  test('a count picks the English form English needs', () {
    final en = Strings('en');
    expect(en.countForm(1), 'one');
    expect(en.countForm(0), 'other');
    expect(en.countForm(2), 'other');
    expect(en.tn('minutesShort', 1), 'minute');
    expect(en.tn('minutesShort', 2), '2 minutes');
    // The Arabic table keeps its six forms for the reader who chose Arabic.
    final ar = Strings('ar');
    expect(ar.countForm(2), 'two');
    expect(ar.tn('minutesShort', 2), contains('دقيقتان'));
  });
}
