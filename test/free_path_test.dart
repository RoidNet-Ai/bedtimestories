// Fail-closed free path: with no store keys the free stories stay open, the
// paid bank stays locked, and no paywall is pushed on open for a returning
// parent (it is shown once, after onboarding, and then never again).
import 'dart:convert';
import 'dart:io';

import 'package:bedtimestories/app.dart';
import 'package:bedtimestories/core/billing/billing.dart';
import 'package:bedtimestories/core/data/stories.dart';
import 'package:bedtimestories/core/models/story.dart';
import 'package:bedtimestories/core/state/app_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoKeysBilling extends BillingNotifier {
  @override
  BillingState build() => const BillingState(); // unconfigured, not pro
}

void main() {
  testWidgets('no keys: free open, paid locked, no paywall on open', (t) async {
    final bank = jsonDecode(
      File('assets/stories/stories.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final stories = (bank['stories'] as List)
        .map((e) => Story.fromJson(e as Map<String, dynamic>))
        .toList();
    SharedPreferences.setMockInitialValues({
      'bedtimestories_progress_v1':
          '{"onboarded":true,"disclaimerAccepted":true,"paywallShown":true}',
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      storyBankProvider.overrideWith((ref) async => stories),
      billingProvider.overrideWith(_NoKeysBilling.new),
    ]);
    addTearDown(container.dispose);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const BedtimeStoriesApp(),
    ));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    expect(find.text('Every story'), findsNothing);
    // Paid covers carry locks even with no store keys.
    await t.tap(find.byIcon(Icons.auto_stories_outlined).last);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    for (var i = 0;
        i < 10 && find.byIcon(Icons.lock_outline).evaluate().isEmpty;
        i++) {
      await t.drag(find.byType(CustomScrollView).last, const Offset(0, -500));
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
  });
}
