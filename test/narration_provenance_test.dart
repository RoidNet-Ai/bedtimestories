import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every clip must record what produced it. The library could not answer
/// "which voice is this?" on 2026-12-13, and the answer turned out to be two
/// voices in one library. This test is the thing that stops that happening
/// again in silence.
void main() {
  final lengths = (jsonDecode(
          File('assets/stories/audio_lengths.json').readAsStringSync())
      as Map<String, dynamic>)['seconds'] as Map<String, dynamic>;
  final prov = jsonDecode(File('narration/provenance.json').readAsStringSync())
      as Map<String, dynamic>;
  final clips = prov['clips'] as Map<String, dynamic>;

  test('every clip records its engine and its voice', () {
    final missing = lengths.keys.where((id) => !clips.containsKey(id)).toList();
    expect(missing, isEmpty,
        reason: 'clips with no provenance entry: $missing. '
            'Run scripts/clip_provenance.py --measure-all.');
    for (final id in lengths.keys) {
      final e = clips[id] as Map<String, dynamic>;
      expect(e['voice'], isNotNull, reason: '$id has no voice');
      expect(e['engine'], isNotNull, reason: '$id has no engine');
      final measured = e['measured'] as Map<String, dynamic>?;
      expect(measured?['median_f0_hz'], isNotNull,
          reason: '$id has no measured pitch; the voice cannot be identified '
              'from the audio without it');
    }
  });

  test('a clip that predates provenance says so in words', () {
    for (final id in lengths.keys) {
      final e = clips[id] as Map<String, dynamic>;
      if (e['voice'] == 'unrecorded') {
        expect((e['note'] as String?)?.isNotEmpty, isTrue,
            reason: '$id has no recorded voice and no note saying why');
      }
    }
  });

  test('no clip silently joins the low voice without being named', () {
    // The nine low-voice clips are known and being repaired. A tenth would be
    // a new mistake, not the old one.
    final low = <String>[];
    for (final id in lengths.keys) {
      final m = (clips[id] as Map<String, dynamic>)['measured']
          as Map<String, dynamic>;
      final f0 = (m['median_f0_hz'] as num).toDouble();
      if (f0 < 165) low.add(id);
    }
    low.sort();
    expect(low, ['s51', 's52', 's53', 's54', 's55', 's56', 's57', 's58', 's59'],
        reason: 'the low-voice set changed: $low');
  });
}
