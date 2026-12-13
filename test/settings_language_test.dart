// The language control used to be stretched across its row, which put its
// chevron at the far edge of the screen, away from the value it belongs to.
// It stays compact and beside its label now, and this keeps it that way.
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

void main() {
  testWidgets('the language control stays beside its label', (t) async {
    final raw =
        jsonDecode(File('assets/stories/stories.json').readAsStringSync())
            as Map<String, dynamic>;
    final stories = (raw['stories'] as List)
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
    await t.tap(find.text('الإعدادات'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));

    final dropdown = find.byType(DropdownButton<String>);
    expect(dropdown, findsOneWidget);
    final width = t.getSize(dropdown).width;
    final screen = t.view.physicalSize.width / t.view.devicePixelRatio;
    expect(width, lessThan(screen * 0.6),
        reason: 'the language control is stretched across the row again '
            '($width of $screen)');
  });
}
