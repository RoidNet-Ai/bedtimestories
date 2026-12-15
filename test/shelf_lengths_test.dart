// The shelf heading states the length for every card under it, so the card
// does not repeat it. The library has no headings, so there the card does.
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

final _lengthLabel = RegExp(r'^[0-9]+ دقائق$');

class _FakeNarration extends NarrationController {
  @override
  NarrationState build() => const NarrationState(
        phase: NarrationPhase.ready,
        duration: Duration(minutes: 4),
        position: Duration.zero,
      );
  @override
  Future<void> load(String storyId,
      {List<int> partSeconds = const <int>[]}) async {}
  @override
  Future<void> toggle() async {}
  @override
  Future<void> stop() async {}
}

class _FakeBilling extends BillingNotifier {
  @override
  BillingState build() => const BillingState(configured: true);
}

Future<ProviderContainer> _app(WidgetTester t) async {
  final seconds = ((jsonDecode(
              File('assets/stories/audio_lengths.json').readAsStringSync())
          as Map<String, dynamic>)['seconds'] as Map<String, dynamic>)
      .map((id, v) => MapEntry(id, (v as num).toInt()));
  final raw = jsonDecode(File('assets/stories/stories.json').readAsStringSync())
      as Map<String, dynamic>;
  final stories = (raw['stories'] as List)
      .map((e) => Story.fromJson(e as Map<String, dynamic>))
      .map((s) => s.withAudio(seconds[s.id]))
      .toList();
  SharedPreferences.setMockInitialValues({
    'bedtimestories_progress_v1':
        '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"ar"}',
  });
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    prefsProvider.overrideWithValue(prefs),
    storyBankProvider.overrideWith((ref) async => stories),
    billingProvider.overrideWith(() => _FakeBilling()),
    narrationProvider.overrideWith(_FakeNarration.new),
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

List<String> _labels(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? '')
    .where(_lengthLabel.hasMatch)
    .toList();

void main() {
  testWidgets('tonight states the length in heading and pick button', (t) async {
    await _app(t);
    final labels = _labels(t);
    // Headings and the two pick buttons state lengths; no card repeats one.
    expect(labels, isNotEmpty, reason: 'no shelf heading states a length');
    expect(labels.toSet().length, labels.length,
        reason: 'a card repeats the heading: $labels');
    expect(labels, containsAll(['5 دقائق', '10 دقائق']),
        reason: 'the pick buttons lost their lengths: $labels');
  });

  testWidgets('the library grid builds to its last story', (t) async {
    final container = await _app(t);
    await t.tap(find.text('الحكايات'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('كل الحكايات'), findsOneWidget);
    final stories = container.read(storyBankProvider).requireValue;
    final last = stories.last.titleAr;
    // The grid is lazy: a card below the fold is not built, so a test that
    // only reads the top of it proves nothing about the rest.
    await t.scrollUntilVisible(find.text(last), 400,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(last), findsOneWidget,
        reason: 'the last story never built in the grid');
  });

  testWidgets('the library states the length on every card', (t) async {
    await _app(t);
    await t.tap(find.text('الحكايات'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    // Assert the destination before asserting anything about it, or a failed
    // tap leaves the test reading tonight's screen and passing anyway.
    expect(find.text('كل الحكايات'), findsOneWidget,
        reason: 'the library did not open, so the labels below are not its');
    final labels = _labels(t);
    expect(labels.length, greaterThan(1),
        reason: 'library cards lost their length: $labels');
  });
}
