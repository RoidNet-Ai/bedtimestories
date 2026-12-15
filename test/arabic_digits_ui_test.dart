// Every number a parent reads is Latin digits (0-9), whatever widget drew
// it: this walks the real screens and inspects every rendered Text for an
// Arabic-Indic digit.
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

final _arabicIndicDigit = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');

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

List<String> _renderedText(WidgetTester t) {
  final out = <String>[];
  for (final widget in t.widgetList<Text>(find.byType(Text))) {
    if (widget.data != null) out.add(widget.data!);
    final span = widget.textSpan;
    if (span != null) out.add(span.toPlainText());
  }
  return out;
}

void main() {
  testWidgets('every rendered number on the Arabic screens is Latin',
      (t) async {
    final bank =
        jsonDecode(File('assets/stories/stories.json').readAsStringSync())
            as Map<String, dynamic>;
    final stories = (bank['stories'] as List)
        .map((e) => Story.fromJson(e as Map<String, dynamic>))
        .toList();
    SharedPreferences.setMockInitialValues({
      'bedtimestories_progress_v1':
          '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"ar"}',
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      storyBankProvider.overrideWith((ref) async => stories),
      billingProvider.overrideWith(
          () => _FakeBilling(const BillingState(configured: true))),
      narrationProvider.overrideWith(() => _FakeNarration(const NarrationState(
            phase: NarrationPhase.ready,
            playing: true,
            duration: Duration(minutes: 4, seconds: 24),
            position: Duration(minutes: 1, seconds: 12),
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

    final offenders = _renderedText(t).where(_arabicIndicDigit.hasMatch).toList();
    expect(offenders, isEmpty, reason: offenders.join(' | '));

    // Open a story: the page counter and the audio clock live there.
    await t.tap(find.textContaining('دقائق').first);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    final readerOffenders =
        _renderedText(t).where(_arabicIndicDigit.hasMatch).toList();
    expect(readerOffenders, isEmpty, reason: readerOffenders.join(' | '));

    // The elapsed-time label must be big enough to read at a glance.
    final clock = t
        .widgetList<Text>(find.byType(Text))
        .where((w) => (w.data ?? '').contains(':'))
        .toList();
    expect(clock, isNotEmpty, reason: 'the reader lost its elapsed-time label');
    for (final w in clock) {
      expect(w.style?.fontSize, isNotNull,
          reason: 'the clock label inherits a size nobody set');
      expect(w.style!.fontSize!, greaterThanOrEqualTo(13),
          reason: 'the clock label is too small to read');
    }
  });

  testWidgets('the audio label at rest shows the length in Latin digits',
      (t) async {
    final bank =
        jsonDecode(File('assets/stories/stories.json').readAsStringSync())
            as Map<String, dynamic>;
    final stories = (bank['stories'] as List)
        .map((e) => Story.fromJson(e as Map<String, dynamic>))
        .toList();
    SharedPreferences.setMockInitialValues({
      'bedtimestories_progress_v1':
          '{"onboarded":true,"disclaimerAccepted":true,"localeCode":"ar"}',
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      storyBankProvider.overrideWith((ref) async => stories),
      billingProvider.overrideWith(
          () => _FakeBilling(const BillingState(configured: true))),
      narrationProvider.overrideWith(() => _FakeNarration(const NarrationState(
            phase: NarrationPhase.ready,
            playing: false,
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
    await t.tap(find.textContaining('دقائق').first);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));

    final texts = _renderedText(t);
    expect(texts.where(_arabicIndicDigit.hasMatch), isEmpty,
        reason: 'an Arabic-Indic digit reached the reader: $texts');
    // Before playback the label carries the story's length, Latin digits,
    // minutes unpadded: a 4:24 clip reads "4:24".
    expect(texts.contains('4:24'), isTrue,
        reason: 'the length label is not Latin 4:24: $texts');
  });
}
