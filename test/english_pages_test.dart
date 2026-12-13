// The English locale translated the title, the moral and the prompts, and left
// the story itself in Arabic: an English title over an Arabic page. These tests
// hold the two halves together: an English page array has one entry per Arabic
// page, and the reader picks the array the language asks for, falling back to
// the Arabic when a story has not been translated yet.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/models/story.dart';
import 'package:flutter_test/flutter_test.dart';

List<Story> _bank() {
  final raw = jsonDecode(File('assets/stories/stories.json').readAsStringSync())
      as Map<String, dynamic>;
  return (raw['stories'] as List)
      .map((e) => Story.fromJson(e as Map<String, dynamic>))
      .toList();
}

void main() {
  test('an English page array is one page per Arabic page', () {
    final bank = _bank();
    final translated = <String>[];
    for (final s in bank) {
      if (s.pagesEn.isEmpty) continue;
      translated.add(s.id);
      expect(s.pagesEn.length, s.pages.length,
          reason: '${s.id} has ${s.pages.length} Arabic pages and '
              '${s.pagesEn.length} English ones');
      for (var i = 0; i < s.pages.length; i++) {
        expect(s.pagesEn[i].trim(), isNotEmpty,
            reason: '${s.id} page ${i + 1} is empty in English');
      }
    }
    expect(translated, isNotEmpty,
        reason: 'no story carries an English page array yet');
  });

  test('the reader falls back to Arabic where there is no English', () {
    final bank = _bank();
    final translated = bank.firstWhere((s) => s.pagesEn.isNotEmpty);
    final untranslated = bank.where((s) => s.pagesEn.isEmpty).toList();

    expect(translated.pagesIn('en'), translated.pagesEn);
    expect(translated.pagesIn('ar'), translated.pages);
    if (untranslated.isNotEmpty) {
      expect(untranslated.first.pagesIn('en'), untranslated.first.pages,
          reason: 'an untranslated story must fall back to its Arabic pages');
    }
  });
}
