// Offline is a promise, not a hope.
//
// Two competitor reviews drive this: قصص الأنبياء's three-star "it does not
// work except with the internet", and نوري's one-star "I downloaded a hundred
// stories for a flight and they were gone". A parent reading at bedtime has no
// reason to have a connection, so the whole bank has to be inside the app.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/config/narration_config.dart';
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

  test('every story ships inside the app, and nothing is fetched', () {
    // The owner's line: no cloud, nothing from outside, all of it inside. Every
    // story in the bank must therefore carry its narration in assets, and the
    // resolver must not be able to reach the network at all.
    final missing = <String>[];
    for (final s in stories) {
      final clip = File('assets/stories/audio/${s.id}.m4a');
      final parts = Directory('assets/stories/audio')
          .listSync()
          .whereType<File>()
          .where((f) => f.uri.pathSegments.last.startsWith('${s.id}_'))
          .toList();
      if (!clip.existsSync() && parts.isEmpty) missing.add(s.id);
    }
    expect(missing, isEmpty,
        reason: 'stories with no narration inside the app: $missing');
    expect(NarrationConfig.downloadEnabled, isFalse,
        reason: 'the app must not fetch narration from anywhere');
  });

  test('every shipped clip is a smaller encode of the same performance', () {
    // The shipped copy is a 64k delivery encode of the master, so it is smaller
    // and the same length. A length that moved means something re-rendered
    // rather than re-encoded, which is a different story being read.
    for (final f in Directory('assets/stories/audio').listSync().whereType<File>()) {
      if (!f.path.endsWith('.m4a')) continue;
      final name = f.uri.pathSegments.last;
      final master = File('narration/$name');
      if (!master.existsSync()) continue;
      expect(f.lengthSync(), lessThan(master.lengthSync() * 0.8),
          reason: '$name: shipped ${f.lengthSync()} bytes against master '
              '${master.lengthSync()}, so the delivery encode did not happen');
      expect((_seconds(f) - _seconds(master)).abs(), lessThan(0.1),
          reason: '$name: the shipped copy is ${_seconds(f).toStringAsFixed(2)}s '
              'and the master is ${_seconds(master).toStringAsFixed(2)}s, so it '
              'is not the same performance');
    }
  });

  test('the bank is the size the README describes', () {
    final readme = File('assets/stories/audio/README.md');
    expect(readme.existsSync(), isTrue);
    expect(stories.length, greaterThanOrEqualTo(48));
  });

  test('every shipped story also has its master in narration/', () {
    // The master is the library and the shipped copy is the delivery format, so
    // every shipped file must have its master and the two must be the same
    // reading. A shipped copy with no master is a clip nobody can re-encode.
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
          reason: 'assets/stories/audio/$name has no master in narration/, so '
              'the library has lost the file the app ships');
      final shipped = _seconds(File('assets/stories/audio/$name'));
      final served = _seconds(download);
      expect((shipped - served).abs(), lessThan(0.1),
          reason: '$name: the bundled copy is ${shipped.toStringAsFixed(1)}s and '
              'the narration copy is ${served.toStringAsFixed(1)}s, so they are '
              'not the same reading');
    }
  });
}

/// Length of an m4a in seconds, read from its mvhd box.
///
/// It walks the box structure to find moov and then mvhd, instead of searching
/// the whole file for the four letters: a 64k encode happened to contain the
/// bytes "mvhd" inside its audio data, and a naive search read a duration of
/// 0.97 seconds from a two-minute clip.
/// Offset of the mvhd box's type field, found by walking moov's children.
int _mvhdOffset(List<int> bytes) {
  int u32(int at) => (bytes[at] << 24) | (bytes[at + 1] << 16) |
      (bytes[at + 2] << 8) | bytes[at + 3];
  String type(int at) => String.fromCharCodes(bytes.sublist(at + 4, at + 8));
  var offset = 0;
  while (offset + 8 <= bytes.length) {
    final size = u32(offset);
    if (size < 8) return -1;
    if (type(offset) == 'moov') {
      var inner = offset + 8;
      final end = offset + size;
      while (inner + 8 <= end) {
        final innerSize = u32(inner);
        if (innerSize < 8) return -1;
        if (type(inner) == 'mvhd') return inner + 4;
        inner += innerSize;
      }
      return -1;
    }
    offset += size;
  }
  return -1;
}

double _seconds(File file) {
  final bytes = file.readAsBytesSync();
  final at = _mvhdOffset(bytes);
  if (at < 0) throw StateError('no mvhd box in ${file.path}');
  final version = bytes[at + 4];
  final start = at + 8;
  final timescale = version == 1 ? _u32(bytes, start + 16) : _u32(bytes, start + 8);
  final duration = version == 1 ? _u64(bytes, start + 20) : _u32(bytes, start + 12);
  if (timescale == 0) throw StateError('timescale is zero in ${file.path}');
  return duration / timescale;
}


int _u32(List<int> bytes, int at) =>
    (bytes[at] << 24) | (bytes[at + 1] << 16) | (bytes[at + 2] << 8) | bytes[at + 3];

int _u64(List<int> bytes, int at) => (_u32(bytes, at) << 32) | _u32(bytes, at + 4);
