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

  test('every story carries a band, a theme and one moral line', () {
    const bands = {'3-5', '5-7', '7-9'};
    const themes = {
      'animals',
      'kindness',
      'honesty',
      'courage',
      'family',
      'patience',
      'sharing',
      'nature',
      'going-to-sleep',
      'heritage',
    };
    for (final s in stories) {
      expect(bands, contains(s.ageBand), reason: s.id);
      expect(themes, contains(s.theme), reason: s.id);
      expect(s.moralAr.trim(), isNotEmpty, reason: s.id);
      expect(s.moralEn.trim(), isNotEmpty, reason: s.id);
      expect(s.moralAr.split(RegExp(r'\s+')).length,
          lessThanOrEqualTo(16), reason: '${s.id} moral is one line');
      expect(s.cover, isNotNull, reason: s.id);
      expect(s.scenes.length, 3, reason: s.id);
    }
  });

  test('the free set is a real set, not the leftovers', () {
    final free = stories.where((s) => s.free).toList();
    expect(free.length, inInclusiveRange(12, 15));
    for (final band in const ['3-5', '5-7', '7-9']) {
      expect(free.where((s) => s.ageBand == band).length,
          greaterThanOrEqualTo(3),
          reason: band);
    }
    expect(free.map((s) => s.theme).toSet().length, greaterThanOrEqualTo(6));
    expect(free.where((s) => s.minutes == 5), isNotEmpty);
    expect(free.where((s) => s.minutes == 10), isNotEmpty);
    // The free set is spread through the bank, not parked at the front.
    expect(stories.take(10).where((s) => s.free).length,
        greaterThanOrEqualTo(3));
    expect(stories.skip(10).where((s) => s.free).length,
        greaterThanOrEqualTo(3));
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


  test('one moon per night: no story shows two shapes of moon', () {
    // A scene's moon phase is recorded by whoever is looking at that image,
    // at the moment they look. Never filled in from the story text.
    const allowed = {'full', 'crescent', 'none', 'no-sky'};
    // Stories whose art has not been through the moon pass yet. This list only
    // shrinks; a new story that skips the pass fails here.
    const unrecorded = {
      's01', 's02', 's03', 's04', 's05', 's06', 's07', 's08',
      's09', 's10', 's11', 's12', 's13', 's14', 's15', 's16',
      's17', 's18', 's19', 's20', 's21', 's22', 's23', 's24',
      's25', 's26', 's27', 's28', 's29', 's30', 's31', 's32',
      's33', 's34', 's35', 's36',
    };
    final raw = (j['stories'] as List).cast<Map<String, dynamic>>();
    final ids = raw.map((s) => s['id'] as String).toSet();
    for (final id in unrecorded) {
      expect(ids, contains(id), reason: '$id left the bank; drop it from unrecorded');
    }
    for (final s in raw) {
      final id = s['id'] as String;
      final art = s['art'] as Map<String, dynamic>;
      final scenes = (art['scenes'] as List).length;
      final moon = art['moon'];
      if (moon == null) {
        expect(unrecorded, contains(id),
            reason: '$id has no moon phase recorded. Look at its cover and '
                'every scene, then record what the sky actually shows.');
        continue;
      }
      expect(unrecorded, isNot(contains(id)),
          reason: '$id now has a phase; take it off the unrecorded list');
      expect(moon, isA<List>(), reason: id);
      final phases = (moon as List).cast<String>();
      expect(phases.length, scenes + 1,
          reason: '$id: one entry for the cover and one for each of its $scenes scenes');
      for (final p in phases) {
        expect(allowed, contains(p), reason: '$id: "$p" is not a phase');
      }
      final seen = phases.where((p) => p != 'none' && p != 'no-sky').toSet();
      expect(seen.length, lessThanOrEqualTo(1),
          reason: '$id: the moon changes shape inside one night ($seen)');
    }
  });
}
