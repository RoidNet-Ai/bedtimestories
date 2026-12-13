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

  test('the bundled set is exactly the twenty shortest stories', () {
    // The rule, not a number of files: a parent should have a real library
    // before anything is downloaded, and the cheapest twenty to bundle are the
    // twenty shortest. If a story is added or a clip is re-measured, this test
    // says which way the starter set should move.
    final lengths = jsonDecode(
        File('assets/stories/audio_lengths.json').readAsStringSync()) as Map;
    final seconds = (lengths['seconds'] as Map).cast<String, num>();
    final shortest = (seconds.keys.toList()
          ..sort((a, b) => seconds[a]!.compareTo(seconds[b]!)))
        .take(20)
        .toSet();
    final bundled = Directory('assets/stories/audio')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.m4a'))
        .map((n) => n.split('.').first.split('_').first)
        .toSet();
    expect(bundled, shortest,
        reason: 'bundled but not among the twenty shortest: '
            '${bundled.difference(shortest)}; among the shortest but not '
            'bundled: ${shortest.difference(bundled)}');
  });

  test('every clip that is not bundled can still be downloaded', () {
    // The library button and the first open both fetch from narration/ over
    // NarrationConfig.remoteBaseUrl. A missing file there is a story that
    // cannot be read on a plane even after pressing the button.
    final lengths = jsonDecode(
        File('assets/stories/audio_lengths.json').readAsStringSync()) as Map;
    final seconds = (lengths['seconds'] as Map).cast<String, num>();
    final parts = ((lengths['parts'] as Map?) ?? const {}).cast<String, List>();
    var downloadable = 0;
    for (final id in seconds.keys) {
      final names = parts[id] == null
          ? ['$id.m4a']
          : [for (var i = 1; i <= parts[id]!.length; i++) '${id}_$i.m4a'];
      for (final name in names) {
        final bundled = File('assets/stories/audio/$name');
        if (bundled.existsSync()) {
          expect(bundled.lengthSync(), greaterThan(20000),
              reason: '$name is bundled and is a stub');
          continue;
        }
        final served = File('narration/$name');
        expect(served.existsSync(), isTrue,
            reason: '$id is not bundled and $name is not in narration/ '
                'either, so it cannot be downloaded');
        expect(served.lengthSync(), greaterThan(20000),
            reason: '$name in narration/ is a stub');
        downloadable++;
      }
    }
    expect(downloadable, greaterThan(20),
        reason: 'most of the bank is meant to be downloaded, not shipped');
  });

  test('the bank is the size the README describes', () {
    final readme = File('assets/stories/audio/README.md');
    expect(readme.existsSync(), isTrue);
    expect(stories.length, greaterThanOrEqualTo(48));
  });
}
