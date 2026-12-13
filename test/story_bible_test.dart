// The art gate is my eyes, and what my eyes keep catching is continuity: a prop
// that changes appearance and a named character's clothing that drifts between
// pages. The story bible is what stopped it. Measured: s38 cost 7 generations
// with 3 rejections, two of them continuity; s39, written to a bible with the
// accepted cover passed in as a reference, cost 6 with 1; s40 cost 5 with 1;
// s41 cost 5 with none.
//
// So a story written from here on carries a bible, and this fails if one is
// missing rather than leaving the practice to be skipped quietly on a busy day.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The first story written to a bible. Earlier stories predate the practice and
/// are not retro-fitted: a bible invented after the art was made is a
/// description, not a plan, and it would not have caught anything.
const int _firstStoryWithBible = 39;

void main() {
  test('every story written since the bible practice has a bible', () {
    final raw = jsonDecode(
            File('assets/stories/stories.json').readAsStringSync())
        as Map<String, dynamic>;
    final ids = (raw['stories'] as List)
        .map((s) => (s as Map<String, dynamic>)['id'] as String)
        .toList();

    final missing = <String>[];
    final thin = <String>[];
    for (final id in ids) {
      final number = int.parse(id.substring(1));
      if (number < _firstStoryWithBible) continue;
      final file = File('docs/story-bibles/$id.md');
      if (!file.existsSync()) {
        missing.add(id);
        continue;
      }
      // A bible has to be a plan: who is in it, where it is, and what must not
      // be in each image. A stub with a title in it is not that.
      final text = file.readAsStringSync();
      if (text.length < 600) thin.add('$id (${text.length} chars)');
    }

    expect(missing, isEmpty,
        reason: 'these stories have no story bible: $missing');
    expect(thin, isEmpty,
        reason: 'these bibles are too thin to have guided anything: $thin');
  });

  test('the bible practice covers the newest stories, not just old ones', () {
    final raw = jsonDecode(
            File('assets/stories/stories.json').readAsStringSync())
        as Map<String, dynamic>;
    final ids = (raw['stories'] as List)
        .map((s) => (s as Map<String, dynamic>)['id'] as String)
        .toList();
    final newest = ids.reduce((a, b) =>
        int.parse(a.substring(1)) >= int.parse(b.substring(1)) ? a : b);
    expect(File('docs/story-bibles/$newest.md').existsSync(), isTrue,
        reason: 'the newest story in the bank, $newest, has no bible');
  });
}
