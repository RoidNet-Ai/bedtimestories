// The shelf used to promise a band (five or ten minutes) while the reader
// played a clip of a different length. The card now states the length of the
// clip that plays, read from the audio by scripts/audio_lengths.py. These
// tests keep that number honest: every story has a measured clip, the number
// is derived from it, and the shelves are built from the real lengths.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, List<int>> _parts() {
  final j = jsonDecode(
          File('assets/stories/audio_lengths.json').readAsStringSync())
      as Map<String, dynamic>;
  final raw = (j['parts'] as Map<String, dynamic>?) ?? const {};
  return raw.map((id, v) => MapEntry(id, (v as List).cast<num>().map((n) => n.toInt()).toList()));
}

Map<String, int> _manifest() {
  final j = jsonDecode(
          File('assets/stories/audio_lengths.json').readAsStringSync())
      as Map<String, dynamic>;
  return (j['seconds'] as Map<String, dynamic>)
      .map((id, v) => MapEntry(id, (v as num).toInt()));
}

List<Story> _bank(Map<String, int> seconds) {
  final j = jsonDecode(File('assets/stories/stories.json').readAsStringSync())
      as Map<String, dynamic>;
  return (j['stories'] as List)
      .map((e) => Story.fromJson(e as Map<String, dynamic>))
      .map((s) => s.withAudio(seconds[s.id]))
      .toList();
}

void main() {
  final seconds = _manifest();
  final stories = _bank(seconds);

  test('every story in the bank has a measured clip', () {
    final missing = stories
        .where((s) => s.audioSeconds == null)
        .map((s) => s.id)
        .toList();
    expect(missing, isEmpty,
        reason: 'these stories have no measured clip: $missing');
    expect(seconds.length, stories.length,
        reason: 'the manifest and the bank disagree on how many clips exist');
  });

  test('the number on the card is derived from the clip', () {
    for (final s in stories) {
      final expected = (s.audioSeconds! + 30) ~/ 60;
      expect(s.lengthMinutes, expected,
          reason: '${s.id}: ${s.audioSeconds}s should read as $expected');
      expect(s.lengthMinutes, greaterThan(0), reason: s.id);
    }
  });

  test('a shelf of real lengths answers the hero question', () {
    final lengths = stories.map((s) => s.lengthMinutes).toSet().toList()..sort();
    expect(lengths, isNot(contains(10)),
        reason: 'a story still claims ten minutes, but the longest clip is '
            '${stories.map((s) => s.audioSeconds!).reduce((a, b) => a > b ? a : b)}s');
    for (final minutes in lengths) {
      final picked = pickStory(stories, const [], minutes);
      expect(picked.lengthMinutes, minutes,
          reason: 'picking $minutes minutes gave ${picked.id} '
              '(${picked.audioSeconds}s)');
    }
  });

  test('a split story adds up to the length its card states', () {
    final parts = _parts();
    expect(parts, isNotEmpty,
        reason: 'no story is read in parts, so this check proves nothing');
    for (final entry in parts.entries) {
      final total = seconds[entry.key];
      expect(total, isNotNull, reason: '${entry.key} has parts but no total');
      expect(entry.value.reduce((a, b) => a + b), total,
          reason: '${entry.key}: the parts must sum to the number on the card');
      expect(entry.value.length, greaterThan(1),
          reason: '${entry.key}: a single clip belongs in the plain name');
    }
  });
}
