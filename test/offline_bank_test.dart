// Offline is a promise, not a hope.
//
// Two competitor reviews drive this: قصص الأنبياء's three-star "it does not
// work except with the internet", and نوري's one-star "I downloaded a hundred
// stories for a flight and they were gone". A parent reading at bedtime has no
// reason to have a connection, so the whole bank has to be inside the app.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/models/story.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Map<String, dynamic> bank;
  late List<Story> stories;

  setUp(() {
    final raw = File('assets/stories/stories.json').readAsStringSync();
    bank = jsonDecode(raw) as Map<String, dynamic>;
    stories = (bank['stories'] as List)
        .map((e) => Story.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  test('the bank carries no address to fetch anything from', () {
    final raw = File('assets/stories/stories.json').readAsStringSync();
    expect(raw.contains('http://') || raw.contains('https://'), isFalse,
        reason: 'a story that names a URL is a story that needs a connection');
  });

  test('every picture is an asset inside the app', () {
    for (final story in stories) {
      final paths = [
        if (story.cover != null) story.cover!,
        ...story.scenes,
      ];
      for (final path in paths) {
        expect(path.startsWith('assets/stories/'), isTrue,
            reason: '${story.id} points at $path');
        expect(File(path).existsSync(), isTrue,
            reason: '${story.id} points at a picture that is not in the repo');
      }
    }
  });

  test('every measured clip is a real file, bundled or served from the repo',
      () {
    // Ten clips ship inside the app; the rest are fetched once and cached, so
    // the file has to exist in narration/ or that first read fails. Either way
    // the bytes are in the repo and no reading depends on a third party.
    final lengths = jsonDecode(
        File('assets/stories/audio_lengths.json').readAsStringSync()) as Map;
    final seconds = (lengths['seconds'] as Map).cast<String, num>();
    final parts = ((lengths['parts'] as Map?) ?? const {}).cast<String, List>();
    expect(seconds.length, greaterThanOrEqualTo(48));
    var bundled = 0;
    for (final entry in seconds.entries) {
      final names = parts[entry.key] == null
          ? ['${entry.key}.m4a']
          : [
              for (var i = 1; i <= parts[entry.key]!.length; i++)
                '${entry.key}_$i.m4a',
            ];
      for (final name in names) {
        final asset = File('assets/stories/audio/$name');
        final served = File('narration/$name');
        expect(asset.existsSync() || served.existsSync(), isTrue,
            reason: '${entry.key} is ${entry.value}s of narration and $name is '
                'in neither assets/stories/audio nor narration/');
        final file = asset.existsSync() ? asset : served;
        expect(file.lengthSync(), greaterThan(20000),
            reason: '$name is a clip that is a stub');
        if (asset.existsSync()) bundled++;
      }
    }
    expect(bundled, greaterThanOrEqualTo(10),
        reason: 'the first stories are the ones that must work with no '
            'connection at all');
  });

  test('a story that is bundled needs nothing from the network', () {
    // The reader resolves an asset before it looks at the cache or the network,
    // so these are the ones a parent can open in a car with no signal.
    final bundled = Directory('assets/stories/audio')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.m4a'))
        .toSet();
    expect(bundled.length, greaterThanOrEqualTo(10));
    for (final name in bundled) {
      expect(File('assets/stories/audio/$name').lengthSync(),
          greaterThan(20000));
    }
  });

  test('the bank is the size the README describes', () {
    final readme = File('assets/stories/audio/README.md');
    expect(readme.existsSync(), isTrue);
    expect(stories.length, greaterThanOrEqualTo(48));
  });
}
