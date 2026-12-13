// A 2-star review of the biggest Arabic story app asks for a way to keep the
// stories a child wants again. This is that, on the shelf and in the reader.
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/audio/narration_player.dart';
import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNarration extends NarrationController {
  _FakeNarration(this._initial);
  final NarrationState _initial;
  @override
  NarrationState build() => _initial;
  @override
  Future<void> load(String storyId,
      {List<int> partSeconds = const <int>[]}) async {}
  @override
  Future<void> toggle() async {}
  @override
  Future<void> stop() async {}
}

class _FakeBilling extends BillingNotifier {
  _FakeBilling(this._state);
  final BillingState _state;
  @override
  BillingState build() => _state;
}

List<Story> _bank() {
  final json =
      jsonDecode(File('assets/stories/stories.json').readAsStringSync())
          as Map<String, dynamic>;
  return (json['stories'] as List)
      .map((e) => Story.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<ProviderContainer> _app(WidgetTester t, String progressJson) async {
  SharedPreferences.setMockInitialValues({
    'bedtimestories_progress_v1': progressJson,
  });
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    prefsProvider.overrideWithValue(prefs),
    storyBankProvider.overrideWith((ref) async => _bank()),
    billingProvider
        .overrideWith(() => _FakeBilling(const BillingState(configured: true))),
    narrationProvider.overrideWith(() => _FakeNarration(const NarrationState(
          phase: NarrationPhase.ready,
          duration: Duration(minutes: 4, seconds: 24),
          position: Duration.zero,
        ))),
  ]);
  addTearDown(container.dispose);
  t.view.physicalSize = const Size(1500, 2600);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(UncontrolledProviderScope(
      container: container, child: const BedtimeStoriesApp()));
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 1));
  return container;
}

void main() {
  test('a favorite survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    await container.read(storiesProvider.notifier).toggleFavorite('s02');

    final reopened = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(reopened.dispose);
    expect(reopened.read(storiesProvider).favoriteIds, ['s02']);

    await reopened.read(storiesProvider.notifier).toggleFavorite('s02');
    expect(reopened.read(storiesProvider).favoriteIds, isEmpty);
  });

  testWidgets('the heart in the reader keeps a story, and the shelf can show '
      'only the kept ones', (t) async {
    final container = await _app(t,
        '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"ar"}');

    // Into a story from tonight's shelf, then the heart in the reader bar.
    await t.tap(find.textContaining('دقائق').first);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    await t.tap(find.byIcon(Icons.favorite_border));
    await t.pump(const Duration(seconds: 1));
    final kept = container.read(storiesProvider).favoriteIds;
    expect(kept, hasLength(1), reason: 'the heart did not keep the story');
    expect(find.byIcon(Icons.favorite), findsOneWidget);

    // Back to the shelf: the filter shows that story and nothing else.
    await t.tap(find.byIcon(Icons.close));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('الحكايات'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byIcon(Icons.favorite_border));
    await t.pump(const Duration(seconds: 1));

    final stories = _bank();
    final keptStory = stories.firstWhere((s) => s.id == kept.first);
    final other = stories.firstWhere((s) => s.id != kept.first && s.free);
    expect(find.text(keptStory.titleAr), findsOneWidget,
        reason: 'the kept story is missing from the favorites shelf');
    expect(find.text(other.titleAr), findsNothing,
        reason: 'the favorites shelf shows stories that are not kept');
    // The shelf has to say what it is, not repeat the all-stories instructions.
    expect(find.textContaining('الحكايات التي وضعت قلبًا عليها'), findsOneWidget,
        reason: 'the favorites shelf still shows the all-stories subtitle');
    expect(find.textContaining('اختر حكاية بنفسك'), findsNothing,
        reason: 'the all-stories subtitle is still on the favorites shelf');
  });

  testWidgets('home leads to the favorites shelf, so the heart is not a dead '
      'promise', (t) async {
    final container = await _app(t,
        '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"ar",'
        '"favoriteIds":["s02"]}');
    expect(container.read(storiesProvider).favoriteIds, ['s02']);

    // The way in is on tonight's screen, below the shelves.
    final link = find.textContaining('المفضلة (');
    // Visible without scrolling: a link under six shelves is a link nobody
    // finds.
    expect(link, findsOneWidget, reason: 'home offers no way to the shelf');
    await t.tap(link);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));

    expect(find.text('المفضلة فقط'), findsOneWidget,
        reason: 'tapping the link did not land on the favorites shelf');
    final kept = _bank().firstWhere((s) => s.id == 's02');
    expect(find.text(kept.titleAr), findsOneWidget);
  });

  testWidgets('an empty favorites shelf explains itself', (t) async {
    await _app(t,
        '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"ar"}');
    await t.tap(find.text('الحكايات'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byIcon(Icons.favorite_border));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('لا حكاية في المفضلة'), findsOneWidget);
  });
}
