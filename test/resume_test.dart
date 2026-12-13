// Keeping the place: a story read over two nights opens where the parent
// stopped, and a story heard to the end does not offer a place at all.
//
// The complaint behind this is a real one, from نوري's reviews: a parent who
// lost where they were in a book cancelled a subscription over it.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/core/audio/narration_player.dart';
import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:bedtimestories/features/reader/reader_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stands in for the player and records what the reader asked it to do.
class _Recording extends NarrationController {
  _Recording(this._initial);
  final NarrationState _initial;
  final List<Duration> seeks = <Duration>[];
  int toggles = 0;

  @override
  NarrationState build() => _initial;
  @override
  Future<void> load(String storyId,
      {List<int> partSeconds = const <int>[]}) async {}
  @override
  Future<void> toggle() async => toggles++;
  // A real player reports the new position back, and the reader draws the
  // clock and the start-over chip from that report, so the fake has to do the
  // same or it would be testing a screen no player can produce.
  @override
  Future<void> seek(Duration position) async {
    seeks.add(position);
    state = state.copyWith(position: position);
  }
  @override
  Future<void> stop() async {}
}

void main() {
  const key = 'bedtimestories_progress_v1';

  Future<ProviderContainer> container(
      [Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    return c;
  }

  group('saved place', () {
    test('a place survives into the file and reads back', () async {
      final c = await container();
      await c.read(storiesProvider.notifier).savePosition(
          's01', const Duration(minutes: 1, seconds: 24));

      final prefs = c.read(prefsProvider);
      final parsed = StoriesProgress.fromJson(
          jsonDecode(prefs.getString(key)!) as Map<String, dynamic>);
      expect(parsed.positions['s01'], 84);
      expect(c.read(storiesProvider.notifier).savedPosition('s01'),
          const Duration(seconds: 84));
    });

    test('under ten seconds is a corrected tap, not a place', () async {
      final c = await container();
      await c
          .read(storiesProvider.notifier)
          .savePosition('s01', const Duration(seconds: 9));
      expect(c.read(storiesProvider).positions, isEmpty);
    });

    test('clearing removes it, and clearing twice is quiet', () async {
      final c = await container();
      final notifier = c.read(storiesProvider.notifier);
      await notifier.savePosition('s01', const Duration(seconds: 84));
      await notifier.clearPosition('s01');
      expect(c.read(storiesProvider).positions, isEmpty);
      await notifier.clearPosition('s01');
      expect(c.read(storiesProvider).positions, isEmpty);
    });

    test('a file written before this key existed still loads', () async {
      final c = await container({
        key: '{"onboarded":true,"readIds":["s01"]}',
      });
      final progress = c.read(storiesProvider);
      expect(progress.onboarded, isTrue);
      expect(progress.readIds, ['s01']);
      expect(progress.positions, isEmpty);
    });

    test('a malformed entry is dropped, not fatal', () async {
      final progress = StoriesProgress.fromJson({
        'positions': {'s01': 84, 's02': 'eighty'},
      });
      expect(progress.positions, {'s01': 84});
    });
  });

  group('the reader offers the place back', () {
    late Story story;

    setUp(() {
      final bank =
          jsonDecode(File('assets/stories/stories.json').readAsStringSync())
              as Map<String, dynamic>;
      story = Story.fromJson(
          (bank['stories'] as List).first as Map<String, dynamic>);
    });

    Future<_Recording> pump(
      WidgetTester t,
      NarrationState state, {
      Map<String, int> positions = const {},
    }) async {
      SharedPreferences.setMockInitialValues({
        key: jsonEncode({
          'onboarded': true,
          'disclaimerAccepted': true,
          'localeCode': 'ar',
          'positions': positions,
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final fake = _Recording(state);
      final container = ProviderContainer(overrides: [
        prefsProvider.overrideWithValue(prefs),
        storyBankProvider.overrideWith((ref) async => [story]),
        narrationProvider.overrideWith(() => fake),
      ]);
      addTearDown(container.dispose);
      t.view.physicalSize = const Size(1170, 2532);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: ReaderPage(args: ReaderArgs(story: story)),
        ),
      ));
      await t.pump(const Duration(milliseconds: 200));
      return fake;
    }

    const ready = NarrationState(
      phase: NarrationPhase.ready,
      duration: Duration(minutes: 4, seconds: 24),
    );

    testWidgets('the reader parks at the saved place and offers the start',
        (t) async {
      final fake = await pump(t, ready, positions: {story.id: 84});
      expect(fake.seeks, [const Duration(seconds: 84)],
          reason: 'opening the story has to put the player where it stopped, '
              'not leave a parent to find the place again');
      expect(fake.toggles, 0,
          reason: 'parked, not playing: a bedtime story does not start itself');
      expect(find.text('من البداية'), findsOneWidget);
      await t.tap(find.text('من البداية'));
      await t.pump();
      expect(fake.seeks.last, Duration.zero,
          reason: 'starting over is one tap from the parked place');
    });

    testWidgets('a story with no saved place opens at the beginning',
        (t) async {
      final fake = await pump(t, ready);
      expect(fake.seeks, isEmpty);
      expect(find.text('من البداية'), findsNothing);
    });

    testWidgets('a story heard to the end offers no place', (t) async {
      // 260s of a 264s story: four seconds left is not a place to return to.
      final fake = await pump(t, ready, positions: {story.id: 260});
      expect(fake.seeks, isEmpty);
      expect(find.text('من البداية'), findsNothing);
    });

    testWidgets('a reading in motion does not offer to move itself',
        (t) async {
      await pump(
        t,
        const NarrationState(
          phase: NarrationPhase.ready,
          duration: Duration(minutes: 4, seconds: 24),
          position: Duration(seconds: 40),
          playing: true,
        ),
        positions: {story.id: 84},
      );
      expect(find.text('من البداية'), findsNothing);
    });
  });
}
