// The shelf stopped selling five and ten minute stories when the clips turned
// out to be three to eight. The store listing is the copy a buyer and a
// reviewer read, so it has to say what the app actually does, and this keeps
// it from drifting back.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The listing is Arabic only, like the app, so these are the files a buyer
// and a reviewer actually read.
const _copy = [
  'fastlane/metadata/android/ar/full_description.txt',
  'fastlane/metadata/android/ar/short_description.txt',
];

void main() {
  final clipSeconds =
      ((jsonDecode(File('assets/stories/audio_lengths.json').readAsStringSync())
                  as Map<String, dynamic>)['seconds'] as Map<String, dynamic>);
  final seconds = clipSeconds.values.map((v) => (v as num).toInt()).toList();
  final shortest = (seconds.reduce((a, b) => a < b ? a : b) + 30) ~/ 60;
  final longest = (seconds.reduce((a, b) => a > b ? a : b) + 30) ~/ 60;

  test('the store copy does not promise five and ten minute stories', () {
    expect(_copy, isNotEmpty, reason: 'the subject of this test must not be empty, or it passes over nothing');
    for (final path in _copy) {
      final text = File(path).readAsStringSync();
      for (final phrase in [
        'خمس دقائق',
        'أو عشرًا',
        'خمس أو عشر',
        'five minutes or ten',
        '5 or 10 minutes',
        '5 to 10 minutes',
      ]) {
        expect(text.contains(phrase), isFalse,
            reason: '$path still says "$phrase"');
      }
    }
  });

  test('a narration claim in the copy is backed by a clip per story', () {
    final stories = (jsonDecode(
                File('assets/stories/stories.json').readAsStringSync())
            as Map<String, dynamic>)['stories'] as List;
    expect(_copy, isNotEmpty, reason: 'the subject of this test must not be empty, or it passes over nothing');
    for (final path in _copy) {
      final text = File(path).readAsStringSync();
      final claims = text.contains('مسجّلة') || text.contains('narrated');
      if (!claims) continue;
      final missing = stories
          .map((s) => (s as Map<String, dynamic>)['id'] as String)
          .where((id) => !clipSeconds.containsKey(id))
          .toList();
      expect(missing, isEmpty,
          reason: '$path promises narration but these stories have no clip: '
              '$missing');
    }
  });

  test('the range the store copy states is the range the clips have', () {
    final range = RegExp(r'من (ثلاث|أربع|خمس|ست|سبع|ثمان|تسع|عشر) .{0,12}(ثمان|تسع|عشر)|'
        r'(three|four|five|six|seven|eight|nine|ten) (?:minutes )?to (three|four|five|six|seven|eight|nine|ten)');
    final words = {
      'three': 3, 'four': 4, 'five': 5, 'six': 6,
      'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
    };
    for (final path in _copy) {
      final text = File(path).readAsStringSync();
      for (final m in RegExp(r'(\d+) to (\d+) minutes').allMatches(text)) {
        final lo = int.parse(m.group(1)!);
        final hi = int.parse(m.group(2)!);
        expect(lo, greaterThanOrEqualTo(shortest),
            reason: '$path starts its range below the shortest clip');
        expect(hi, lessThanOrEqualTo(longest),
            reason: '$path ends its range above the longest clip');
      }
      for (final m in RegExp(r'من (\d+) إلى (\d+)').allMatches(text)) {
        final lo = int.parse(m.group(1)!);
        final hi = int.parse(m.group(2)!);
        expect(lo, greaterThanOrEqualTo(shortest),
            reason: '$path starts its range below the shortest clip');
        expect(hi, lessThanOrEqualTo(longest),
            reason: '$path ends its range above the longest clip');
      }
      for (final entry in words.entries) {
        final claim = RegExp('${entry.key} to (\\w+) minutes');
        final hit = claim.firstMatch(text);
        if (hit == null) continue;
        expect(entry.value, greaterThanOrEqualTo(shortest), reason: path);
        final hi = words[hit.group(1)!];
        if (hi != null) {
          expect(hi, lessThanOrEqualTo(longest), reason: path);
        }
      }
      final statesLength = range.hasMatch(text) ||
          text.contains('minutes') ||
          RegExp(r'من \d+ إلى \d+').hasMatch(text);
      expect(statesLength, isTrue,
          reason: '$path states no length at all');
    }
  });
}
