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

  test('the bundled set is exactly the eight shortest stories', () {
    // The rule, not a number of files: the bundled set is the N shortest by
    // measured length, and N is eight because eight stories cover the offline
    // case (a flight, a car, a night with no wifi) at a fifth of the download
    // twenty cost. If a story is added or a clip is re-measured, this test says
    // which way the set should move.
    final lengths = jsonDecode(
        File('assets/stories/audio_lengths.json').readAsStringSync()) as Map;
    final seconds = (lengths['seconds'] as Map).cast<String, num>();
    final shortest = (seconds.keys.toList()
          ..sort((a, b) => seconds[a]!.compareTo(seconds[b]!)))
        .take(8)
        .toSet();
    final bundled = Directory('assets/stories/audio')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.m4a'))
        .map((n) => n.split('.').first.split('_').first)
        .toSet();
    expect(bundled, shortest,
        reason: 'bundled but not among the eight shortest: '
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

  test('every bundled story also has its downloadable clip, and the two agree',
      () {
    // Bundling is chosen by measured length, and a length changes when a clip is
    // re-rendered, so a story can drop out of the bundled twenty at any time. If
    // it had no narration copy it would drop out with nothing to download and the
    // reader would get a story that does not play. Two copies of a bundled story
    // are therefore correct; a bundled copy with no narration copy is the defect.
    final bundled = Directory('assets/stories/audio')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.m4a'))
        .toList()
      ..sort();
    for (final name in bundled) {
      final download = File('narration/$name');
      expect(download.existsSync(), isTrue,
          reason: 'assets/stories/audio/$name has no narration/$name, so if it '
              'dropped out of the bundled twenty it could not be downloaded');
      final shipped = _seconds(File('assets/stories/audio/$name'));
      final served = _seconds(download);
      expect((shipped - served).abs(), lessThan(0.5),
          reason: '$name: the bundled copy is ${shipped.toStringAsFixed(1)}s and '
              'the narration copy is ${served.toStringAsFixed(1)}s, so they are '
              'not the same reading');
    }
  });
}

/// Length of an m4a in seconds, read from its mvhd box.
double _seconds(File file) {
  final bytes = file.readAsBytesSync();
  final at = _findAscii(bytes, 'mvhd');
  if (at < 0) throw StateError('no mvhd box in ${file.path}');
  final version = bytes[at + 4];
  final start = at + 8;
  final timescale = version == 1 ? _u32(bytes, start + 16) : _u32(bytes, start + 8);
  final duration = version == 1 ? _u64(bytes, start + 20) : _u32(bytes, start + 12);
  if (timescale == 0) throw StateError('timescale is zero in ${file.path}');
  return duration / timescale;
}

int _findAscii(List<int> bytes, String ascii) {
  final pattern = ascii.codeUnits;
  for (var i = 0; i + pattern.length <= bytes.length; i++) {
    var hit = true;
    for (var j = 0; j < pattern.length; j++) {
      if (bytes[i + j] != pattern[j]) {
        hit = false;
        break;
      }
    }
    if (hit) return i;
  }
  return -1;
}

int _u32(List<int> bytes, int at) =>
    (bytes[at] << 24) | (bytes[at + 1] << 16) | (bytes[at + 2] << 8) | bytes[at + 3];

int _u64(List<int> bytes, int at) => (_u32(bytes, at) << 32) | _u32(bytes, at + 4);
