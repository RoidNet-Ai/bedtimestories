import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/models/story.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final j = jsonDecode(File('assets/stories/stories.json').readAsStringSync())
      as Map<String, dynamic>;
  final stories = (j['stories'] as List)
      .map((e) => Story.fromJson(e as Map<String, dynamic>))
      .toList();

  test('bank has both lengths and no duplicates', () {
    expect(stories.length, greaterThanOrEqualTo(12));
    expect(stories.where((s) => s.minutes == 5), isNotEmpty);
    expect(stories.where((s) => s.minutes == 10), isNotEmpty);
    final ids = <String>{};
    final titles = <String>{};
    for (final s in stories) {
      expect(ids.add(s.id), isTrue, reason: s.id);
      expect(titles.add(s.titleAr), isTrue, reason: s.id);
      expect([5, 10], contains(s.minutes));
    }
  });

  test('every story is complete and Arabic', () {
    for (final s in stories) {
      expect(s.pages.length, inInclusiveRange(6, 18), reason: s.id);
      expect(s.promptsAr.length, inInclusiveRange(3, 4), reason: s.id);
      expect(s.promptsEn.length, s.promptsAr.length, reason: s.id);
      expect(s.titleEn.trim(), isNotEmpty, reason: s.id);
      for (final page in s.pages) {
        expect(page.trim(), isNotEmpty, reason: s.id);
        expect(page, matches(RegExp(r'[\u0600-\u06FF]')), reason: s.id);
        final words = page.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
        expect(words, inInclusiveRange(15, 110), reason: '${s.id}: $words words');
      }
    }
  });

  test('length matches the label', () {
    for (final s in stories) {
      if (s.minutes == 5) {
        expect(s.wordCount, inInclusiveRange(200, 480), reason: s.id);
      } else {
        expect(s.wordCount, inInclusiveRange(400, 800), reason: s.id);
      }
    }
  });

  test('no borrowed characters or franchises', () {
    final raw = jsonEncode(j);
    for (final name in [
      'سندريلا',
      'علاء الدين',
      'السندباد',
      'بياض الثلج',
      'ليلى والذئب',
      'بامبي',
      'ميكي',
      'سوبرمان',
      'باتمان',
      'إلسا',
      'سيمبا',
      'بيتر بان',
      'علي بابا',
      'Cinderella',
      'Aladdin',
      'Sinbad',
      'Snow White',
      'Mickey',
      'Superman',
      'Batman',
      'Elsa',
      'Simba',
      'Peter Pan',
    ]) {
      expect(raw.contains(name), isFalse, reason: name);
    }
  });

}
