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

  test('no clip sits in the low voice', () {
    // The nine low-voice clips were re-rendered with the agreed voice and the
    // agreed instruction on 2026-12-13, so the set is empty. A clip appearing
    // here is a new mistake, and the test names it.
    final low = <String>[];
    for (final id in lengths.keys) {
      final m = (clips[id] as Map<String, dynamic>)['measured']
          as Map<String, dynamic>;
      final f0 = (m['median_f0_hz'] as num).toDouble();
      if (f0 < 165) low.add(id);
    }
    low.sort();
    expect(low, <String>[],
        reason: 'a clip fell into the low voice: $low');
  });

  test('the delivery instruction is the agreed sentence, word for word', () {
    final file = File('narration/instruction.txt');
    expect(file.existsSync(), isTrue,
        reason: 'narration/instruction.txt is the one narrator; it cannot be '
            'missing');
    const agreed = 'Warm Arabic storyteller reading a bedtime story to a small '
        'child, Modern Standard Arabic, slow and calm, soft smile in the voice, '
        'gentle pauses between sentences, soothing rather than dramatic.';
    expect(file.readAsStringSync().trim(), agreed,
        reason: 'the instruction changed. A different instruction is a '
            'different narrator: if this is deliberate the whole library moves, '
            'not one clip.');
  });

  test('an instruction recorded on a clip is well formed', () {
    final hex = RegExp(r'^[0-9a-f]{64}$');
    for (final id in clips.keys) {
      final e = clips[id] as Map<String, dynamic>;
      final ins = e['instruction'] as String?;
      final sha = e['instruction_sha256'] as String?;
      if (ins == null && sha == null) continue;
      expect(ins, isNotNull, reason: '$id has a hash but no instruction');
      expect(sha, isNotNull, reason: '$id has an instruction but no hash');
      expect(hex.hasMatch(sha!), isTrue,
          reason: '$id records a hash that is not a sha256: $sha');
      expect(ins!.trim(), isNotEmpty, reason: '$id records an empty instruction');
    }
  });

  test('the newest clip carrying an instruction agrees with the file', () {
    // The defect this catches: the instruction file is edited and the library
    // is not re-rendered. When the library is re-rendered, the newest clip is
    // ingested under the new file and the two agree again.
    final carrying = clips.keys
        .where((id) =>
            (clips[id] as Map<String, dynamic>)['instruction'] != null)
        .toList()
      ..sort();
    if (carrying.isEmpty) return;
    final newest = clips[carrying.last] as Map<String, dynamic>;
    final file = File('narration/instruction.txt').readAsStringSync().trim();
    expect(newest['instruction'], file,
        reason: 'narration/instruction.txt no longer matches the instruction '
            '${carrying.last} was rendered with. Either the file was edited '
            'without re-rendering, or the render used a different sentence.');
  });
}
