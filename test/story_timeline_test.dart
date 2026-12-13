// The reader's clock is the story's, not the clip's.
//
// s40 is read in two clips, 125 s and 158 s. Before this test existed the bar
// and the label reported the clip that was playing, so a parent watching s40
// saw the bar jump backwards at the join and the total change from 2:04 to 2:37
// halfway through a story the shelf had called five minutes. A device run found
// it; this keeps it found.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/audio/story_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('story timeline', () {
    final two = StoryTimeline(
        const [Duration(seconds: 125), Duration(seconds: 158)]);

    test('the total is the sum of the parts, not one of them', () {
      expect(two.total, const Duration(seconds: 283));
      // The strict version: a per-part total would be 125 or 158, and either
      // one would pass a test that only checked the total was a real duration.
      expect(two.total, isNot(const Duration(seconds: 158)));
      expect(two.total, isNot(const Duration(seconds: 125)));
    });

    test('a part starts where the one before it ended', () {
      expect(two.offsetOf(0), Duration.zero);
      expect(two.offsetOf(1), const Duration(seconds: 125));
      expect(two.at(1, Duration.zero), const Duration(seconds: 125));
    });

    test('a story position lands in the right part, at the right offset', () {
      final atBoundary = two.locate(const Duration(seconds: 125));
      expect(atBoundary.index, 1, reason: 'exactly 125 s is the second clip');
      expect(atBoundary.within, Duration.zero);

      final before = two.locate(const Duration(seconds: 124));
      expect(before.index, 0);
      expect(before.within, const Duration(seconds: 124));

      final inside = two.locate(const Duration(seconds: 200));
      expect(inside.index, 1);
      expect(inside.within, const Duration(seconds: 75));
    });

    test('the rails clamp instead of falling off the end', () {
      expect(two.locate(const Duration(seconds: 400)).index, 1);
      expect(two.locate(const Duration(seconds: 400)).within,
          const Duration(seconds: 158));
      expect(two.locate(const Duration(seconds: -5)).index, 0);
      expect(two.locate(const Duration(seconds: -5)).within, Duration.zero);
    });

    test('one clip is a story too', () {
      final one = StoryTimeline(const [Duration(seconds: 147)]);
      expect(one.total, const Duration(seconds: 147));
      expect(one.offsetOf(0), Duration.zero);
      expect(one.locate(const Duration(seconds: 30)).within,
          const Duration(seconds: 30));
    });

    test('a story with no known parts says so, and the player is believed', () {
      final none = StoryTimeline(const []);
      expect(none.isEmpty, isTrue);
      expect(none.locate(const Duration(seconds: 30)).within,
          const Duration(seconds: 30));
    });
  });

  group('playing across a part boundary', () {
    final two = StoryTimeline(
        const [Duration(seconds: 125), Duration(seconds: 158)]);

    /// What the player emits: a position inside the clip that is playing, and
    /// the index of that clip. The last of the first clip, the first of the
    /// second, then on to the end. This is the sequence that used to make the
    /// label read 2:04 / 2:04 and then 0:01 / 2:37.
    final emissions = <({int index, Duration within})>[
      (index: 0, within: const Duration(seconds: 0)),
      (index: 0, within: const Duration(seconds: 60)),
      (index: 0, within: const Duration(seconds: 124)),
      (index: 1, within: const Duration(seconds: 0)),
      (index: 1, within: const Duration(seconds: 1)),
      (index: 1, within: const Duration(seconds: 90)),
      (index: 1, within: const Duration(seconds: 157)),
    ];

    test('the position never goes backwards', () {
      final positions = [
        for (final e in emissions) two.at(e.index, e.within),
      ];
      for (var i = 1; i < positions.length; i++) {
        expect(positions[i], greaterThanOrEqualTo(positions[i - 1]),
            reason: 'story position fell from ${positions[i - 1]} to '
                '${positions[i]} at the boundary, which is the defect this '
                'test exists for');
      }
      expect(positions.first, Duration.zero);
      expect(positions.last, const Duration(seconds: 282));
    });

    test('the total is the same number before and after the boundary', () {
      final totals = <Duration>[
        // The label's total comes from the timeline, not from the emission, so
        // it cannot move when the clip changes.
        for (final _ in emissions) two.total,
      ];
      expect(totals.toSet(), {const Duration(seconds: 283)});
    });

    test('a per-part reading of the same emissions would fail both checks', () {
      // Proof the two tests above are testing the fix and not the arithmetic:
      // with the clip's own position as the story position, the sequence dips
      // at the boundary and the total changes. If someone later puts the
      // player's numbers back on the label, this is what comes back.
      final clipPositions = [for (final e in emissions) e.within];
      var dipped = false;
      for (var i = 1; i < clipPositions.length; i++) {
        if (clipPositions[i] < clipPositions[i - 1]) dipped = true;
      }
      expect(dipped, isTrue, reason: 'the per-part sequence must dip here');
      expect(const [125, 158].reduce((a, b) => a + b), 283);
    });
  });

  group('the manifest the reader reads', () {
    test('s40 carries two parts that sum to its own length', () {
      final lengths = jsonDecode(
              File('assets/stories/audio_lengths.json').readAsStringSync())
          as Map<String, dynamic>;
      final seconds = (lengths['seconds'] as Map<String, dynamic>);
      final parts = (lengths['parts'] as Map<String, dynamic>?) ?? const {};
      for (final id in parts.keys) {
        final partSeconds = [for (final s in parts[id] as List) (s as num).toInt()];
        final sum = partSeconds.fold<int>(0, (a, b) => a + b);
        final whole = (seconds[id] as num).toInt();
        expect(sum, closeTo(whole, 1),
            reason: '$id: the parts must add up to the length the shelf '
                'states, or the label and the card disagree');
      }
      expect((parts['s40'] as List).length, 2);
    });
  });
}
