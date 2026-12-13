// Nothing a parent reads in Arabic may show a Latin digit, whatever widget
// drew it: this walks the real screens and inspects every rendered Text.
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

final _latinDigit = RegExp(r'[0-9]');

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
  testWidgets('every rendered number on the Arabic screens is Arabic-Indic',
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

    final offenders = _renderedText(t).where(_latinDigit.hasMatch).toList();
    expect(offenders, isEmpty, reason: offenders.join(' | '));

    // Open a story: the page counter and the audio clock live there.
    await t.tap(find.textContaining('دقائق').first);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    final readerOffenders =
        _renderedText(t).where(_latinDigit.hasMatch).toList();
    expect(readerOffenders, isEmpty, reason: readerOffenders.join(' | '));

    // The elapsed-time label must be big enough that Arabic-Indic digits read
    // as digits. At labelMedium (12) the zero collapses into a dot and the
    // whole label looks like decoration.
    final clock = t
        .widgetList<Text>(find.byType(Text))
        .where((w) => (w.data ?? '').contains(':'))
        .toList();
    expect(clock, isNotEmpty, reason: 'the reader lost its elapsed-time label');
    for (final w in clock) {
      expect(w.style?.fontSize, isNotNull,
          reason: 'the clock label inherits a size nobody set');
      expect(w.style!.fontSize!, greaterThanOrEqualTo(13),
          reason: 'the clock label is too small for Arabic-Indic digits');
    }
  });

  testWidgets('the audio label at rest shows the length, never a dot cluster',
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
    // Almarai's Arabic-Indic zero is a diamond dot, so "٠٠:٠٠" reads as
    // punctuation. Before playback the label must carry the story's length.
    final dots = texts.where((s) => RegExp(r'^[٠\s:]+$').hasMatch(s)).toList();
    expect(dots, isEmpty, reason: 'the audio label is a dot cluster: $dots');
    expect(texts.any((s) => s.contains('٢٤')), isTrue,
        reason: 'the audio label does not show the length at rest: $texts');
    // No padded leading zero either: a 4:24 clip must read "٤:٢٤", not "٠٤:٢٤",
    // because that leading glyph is a dot in this font.
    expect(texts.contains('٤:٢٤'), isTrue,
        reason: 'the length label still opens with a zero: $texts');
    expect(texts.where((s) => RegExp(r'^٠').hasMatch(s)), isEmpty,
        reason: 'a clock label opens with a zero dot: $texts');
  });
}
