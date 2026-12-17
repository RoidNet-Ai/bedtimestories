// The count side of the glyph guard. The other glyph test in this repo asserts
// that a list of misses is empty, and a table read that returned nothing
// satisfies that trivially: an empty read is indistinguishable from a clean
// one. This file reads the shipped table itself, holds every value to the faces
// the app ships, and asserts the counts as floors, so a read that found nothing
// fails here instead of passing.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:bedtimestories/core/l10n/strings.dart';

Set<int> coverage(String path) {
  final bytes = ByteData.sublistView(File(path).readAsBytesSync());
  final covered = <int>{};
  final numTables = bytes.getUint16(4);
  var cmapOffset = -1;
  for (var i = 0; i < numTables; i++) {
    final rec = 12 + i * 16;
    final tag = String.fromCharCodes([
      bytes.getUint8(rec),
      bytes.getUint8(rec + 1),
      bytes.getUint8(rec + 2),
      bytes.getUint8(rec + 3),
    ]);
    if (tag == 'cmap') cmapOffset = bytes.getUint32(rec + 8);
  }
  if (cmapOffset < 0) throw StateError('$path has no cmap table');
  final subtables = bytes.getUint16(cmapOffset + 2);
  for (var i = 0; i < subtables; i++) {
    final rec = cmapOffset + 4 + i * 8;
    final sub = cmapOffset + bytes.getUint32(rec + 4);
    final format = bytes.getUint16(sub);
    if (format == 4) {
      final segX2 = bytes.getUint16(sub + 6);
      final segments = segX2 ~/ 2;
      final ends = sub + 14;
      final starts = ends + segX2 + 2;
      final deltas = starts + segX2;
      final rangeOffsets = deltas + segX2;
      for (var s = 0; s < segments; s++) {
        final start = bytes.getUint16(starts + s * 2);
        final end = bytes.getUint16(ends + s * 2);
        if (start == 0xFFFF) continue;
        final delta = bytes.getInt16(deltas + s * 2);
        final rangeOffset = bytes.getUint16(rangeOffsets + s * 2);
        for (var c = start; c <= end; c++) {
          int glyph;
          if (rangeOffset == 0) {
            glyph = (c + delta) & 0xFFFF;
          } else {
            final at = rangeOffsets + s * 2 + rangeOffset + 2 * (c - start);
            if (at + 1 >= bytes.lengthInBytes) continue;
            glyph = bytes.getUint16(at);
            if (glyph != 0) glyph = (glyph + delta) & 0xFFFF;
          }
          if (glyph != 0) covered.add(c);
        }
      }
    } else if (format == 12) {
      final groups = bytes.getUint32(sub + 12);
      for (var g = 0; g < groups; g++) {
        final at = sub + 16 + g * 12;
        final start = bytes.getUint32(at);
        final end = bytes.getUint32(at + 4);
        final glyph = bytes.getUint32(at + 8);
        if (glyph == 0) continue;
        for (var c = start; c <= end; c++) {
          covered.add(c);
        }
      }
    }
  }
  return covered;
}


/// A line break is a break, not a glyph: the tables carry newlines in the long
/// paragraphs, and no face maps them.
bool drawn(int rune) => rune >= 0x20 && rune != 0x7F;

void main() {
  final faces = {
    'Almarai Regular': coverage('assets/fonts/almarai/Almarai-Regular.ttf'),
    'Almarai Bold': coverage('assets/fonts/almarai/Almarai-Bold.ttf'),
    'Almarai ExtraBold': coverage('assets/fonts/almarai/Almarai-ExtraBold.ttf'),
  };

  test('the shipped table was read, and what was read is drawable', () {
    final shipped = <int>{};
    for (final face in faces.values) {
      shipped.addAll(face);
    }
    final table = Strings.arabicTable;
    var strings = 0;
    var characters = 0;
    final missing = <String>[];
    for (final entry in table.entries) {
      strings++;
      characters += entry.value.length;
      for (final rune in entry.value.runes) {
        if (!drawn(rune) || shipped.contains(rune)) continue;
        missing.add('${entry.key} U+${rune.toRadixString(16).toUpperCase()}');
      }
    }
    expect(missing.toSet(), isEmpty, reason: missing.toSet().join('\n'));
    // Measured at this head on 2026-12-17 in run 50029951883: 141 table strings
    // and 2,344 characters. The floors sit under those so ordinary copy edits
    // do not trip them, and an empty or truncated read does.
    expect(strings, greaterThan(110),
        reason: 'only $strings table strings were read, which is too few to be '
            'the shipped copy, so a pass here would mean nothing');
    expect(characters, greaterThan(1800),
        reason: 'only $characters characters were read');
  });
}
